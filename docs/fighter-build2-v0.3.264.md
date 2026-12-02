## v0.3.264 — Fighter level-one combat

Second Wind uses the bonus-action timer, heals 1d10 + 1 up to effective max HP and recharges after a short or long rest. Defense, Dueling and Great Weapon Fighting apply through live armor and melee calculations. Archery applies to ranged weapons, which use the existing target and cover controls, consume ammunition or a dart, and check short/long range and adjacent threats. This uses the existing attack presentation and immediate hit resolution. Two light melee weapons unlock an off-hand bonus attack after the main-hand attack. The Two-Weapon Fighting style includes the ability modifier in off-hand damage.

The user approved deferring Protection until there is a creature besides the player for enemies to attack. Its saved selection is retained and the option is labeled deferred in the creator. Head portraits and neck work remain deferred. Physical playtesting and signed release verification are separate gates.

Godot 4.5.1 local verification passed seven isolated runs: Fighter on desktop and simulated Android, creator/inventory, world combat, enhancement, rest, and equipped-weapon regressions. Tests covered live ammunition consumption, off-hand action cost, deterministic Great Weapon Fighting rerolls, and Second Wind persistence and recharge.
