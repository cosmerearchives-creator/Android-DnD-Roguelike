#!/usr/bin/env python3
"""Safety regressions for the durable Forests of Hell release coordinator."""
import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import hashlib
import json

MODULE = Path(__file__).with_name('one_take_release.py')
spec = importlib.util.spec_from_file_location('one_take_release', MODULE)
w = importlib.util.module_from_spec(spec)
spec.loader.exec_module(w)


class WorkflowTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.work = self.root / 'dist/local-first/release-workflow'
        (self.root / 'godot').mkdir()
        (self.root / 'version.properties').write_text('versionCode=309\nversionName=0.3.288\n')
        (self.root / 'godot/release-version.json').write_text('{"versionCode":309,"versionName":"0.3.288"}\n')
        self.patchers = [patch.object(w, 'ROOT', self.root), patch.object(w, 'WORK', self.work),
                         patch.object(w, 'STATE', self.work/'active.json'),
                         patch.object(w, 'LOCK', self.work/'run.lock')]
        for p in self.patchers: p.start()

    def tearDown(self):
        for p in reversed(self.patchers): p.stop()
        self.temp.cleanup()

    def test_record_is_atomic_and_archived(self):
        s = w.prepare_state(['Idle 10', 'mobile first person'])
        w.update(s, 'VALIDATING', 'first gate passed')
        self.assertEqual(w.load_json(w.STATE)['stage'], 'VALIDATING')
        self.assertEqual(w.load_json(self.work/'history/v0.3.288.json')['goals'],
                         ['Idle 10', 'mobile first person'])
        self.assertEqual(len(list(self.work.glob('*.tmp'))), 0)

    def test_missing_previous_release_cannot_be_abandoned(self):
        s = w.prepare_state(['Vae facing'])
        w.update(s, 'BLOCKED', 'test failure')
        (self.root/'version.properties').write_text('versionCode=310\nversionName=0.3.289\n')
        (self.root/'godot/release-version.json').write_text('{"versionCode":310,"versionName":"0.3.289"}\n')
        with self.assertRaisesRegex(RuntimeError, 'Previous release is unfinished'):
            w.prepare_state(['new change'])

    def test_repeated_runs_keep_goals(self):
        s = w.prepare_state(['A'])
        w.update(s, 'SOURCE_PUSHED')
        self.assertEqual(w.prepare_state(['B', 'A'])['goals'], ['A', 'B'])

    def test_latest_version_auto_increment_only_when_needed(self):
        with patch.object(w, 'latest_name', return_value='0.3.288'):
            self.assertTrue(w.raise_version_if_needed())
            self.assertFalse(w.raise_version_if_needed())
        self.assertEqual(w.version(), ('0.3.289', 310))

    def test_verified_candidate_requires_full_sha_match(self):
        s = w.prepare_state(['A'])
        s['head'] = 'a'*40
        candidate = self.root/'dist/local-first/v0.3.288'
        candidate.mkdir(parents=True)
        content=b'good signed original'
        (candidate/'Android-DnD-Roguelike.apk').write_bytes(content)
        manifest={'head':s['head'], 'versionName':s['version'], 'assets':{
            'Android-DnD-Roguelike.apk':{'bytes':len(content),'sha256':hashlib.sha256(content).hexdigest()}}}
        (candidate/'local-build-verification.json').write_text(json.dumps(manifest))
        self.assertIsNotNone(w.verified_candidate(s))
        (candidate/'Android-DnD-Roguelike.apk').write_bytes(b'BAD! signed original')
        self.assertIsNone(w.verified_candidate(s))
        (candidate/'Android-DnD-Roguelike.apk').write_bytes(content)
        s['head']='b'*40
        self.assertIsNone(w.verified_candidate(s))

    def test_hosted_release_uses_tag_commit_after_later_tooling_commits(self):
        s = w.prepare_state(['A'])
        s['head'] = 'a'*40
        candidate = self.root/'dist/local-first/v0.3.288'
        candidate.mkdir(parents=True)
        names = {'update.json':b'android manifest', 'windows-update.json':b'windows manifest'}
        assets = {}
        for name, contents in names.items():
            (candidate/name).write_bytes(contents)
            assets[name] = {'bytes':len(contents),'sha256':hashlib.sha256(contents).hexdigest()}
        (candidate/'local-build-verification.json').write_text(json.dumps({
            'head':s['head'], 'versionName':s['version'], 'assets':assets}))
        remote={'targetCommitish':s['head'], 'isDraft':False,'isPrerelease':False,
                'url':'https://example.invalid/v0.3.288',
                'assets':[{'name':n,'size':v['bytes']} for n,v in assets.items()]}
        def fake_checked(args, **kwargs):
            if args[:3] == ['gh','release','download']:
                folder = Path(args[args.index('-D')+1])
                for n, content in names.items():
                    (folder/n).write_bytes(content)
            return ''
        with patch.object(w, 'remote_release', return_value=remote), \
             patch.object(w, 'checked', side_effect=fake_checked), \
             patch.object(w, 'git', side_effect=AssertionError('Must not check newer HEAD')):
            self.assertEqual(w.verify_hosted(s), remote['url'])

    def test_parser_saves_last_passed_gate(self):
        s = w.prepare_state(['A'])
        w.parse_pipeline(s, 'LOCAL_RELEASE PASS export-compact-android elapsed_seconds 18\n')
        self.assertEqual(w.load_json(w.STATE)['stage'], 'BUILDING')
        self.assertEqual(w.load_json(w.STATE)['last_pipeline_step']['name'], 'export-compact-android')
        w.parse_pipeline(s, 'LOCAL_RELEASE BEGIN github-release-upload\n')
        self.assertEqual(w.load_json(w.STATE)['stage'], 'PUBLISHING')
        w.parse_pipeline(s, 'LOCAL_RELEASE FAILED github-release-upload exit 1\n')
        self.assertEqual(w.load_json(w.STATE)['stage'], 'BLOCKED')

    def test_builder_guard_does_not_detect_its_own_file_argument(self):
        self.assertFalse(w.is_release_builder_command(
            r'python scripts\\one_take_release.py run --file scripts/local_release.py --message update'))
        self.assertFalse(w.is_release_builder_command(
            r'python scripts\\one_take_release.py run --file scripts\\local_release.py --file godot/world.gd'))
        self.assertTrue(w.is_release_builder_command(
            r'python scripts/local_release.py --mode publish'))
        self.assertTrue(w.is_release_builder_command(
            r'python.exe "G:\Projects\ForestsOfHell\scripts\local_release.py" --mode publish'))
        self.assertTrue(w.is_release_builder_command(
            r'python.exe G:\Projects\ForestsOfHell\scripts\local_release.py --mode build'))

    def test_exclusive_lock_refuses_parallel_runner(self):
        with w.exclusive():
            with self.assertRaisesRegex(RuntimeError, 'already running'):
                with w.exclusive():
                    pass


if __name__ == '__main__':
    unittest.main(verbosity=2)