"""Report Windows Restart Manager processes locking a specified file (read-only)."""
import ctypes
from ctypes import wintypes
import sys
path = sys.argv[1]
rm = ctypes.WinDLL("rstrtmgr")
class UNIQUE(ctypes.Structure):
    _fields_=[("pid",wintypes.DWORD),("start",wintypes.FILETIME)]
class INFO(ctypes.Structure):
    _fields_=[
        ("process",UNIQUE),("app",wintypes.WCHAR*256),("service",wintypes.WCHAR*64),
        ("type",wintypes.DWORD),("status",wintypes.ULONG),("session",wintypes.DWORD),
        ("restartable",wintypes.BOOL)
    ]
rm.RmStartSession.argtypes=[ctypes.POINTER(wintypes.DWORD),wintypes.DWORD,wintypes.LPWSTR]
rm.RmRegisterResources.argtypes=[wintypes.DWORD,wintypes.UINT,ctypes.POINTER(wintypes.LPCWSTR),wintypes.UINT,ctypes.c_void_p,wintypes.UINT,ctypes.c_void_p]
rm.RmGetList.argtypes=[wintypes.DWORD,ctypes.POINTER(wintypes.UINT),ctypes.POINTER(wintypes.UINT),ctypes.POINTER(INFO),ctypes.POINTER(wintypes.DWORD)]
rm.RmEndSession.argtypes=[wintypes.DWORD]
h=wintypes.DWORD()
key=ctypes.create_unicode_buffer(33)
rc=rm.RmStartSession(ctypes.byref(h),0,key)
if rc:raise RuntimeError(f"StartSession {rc}")
try:
    files=(wintypes.LPCWSTR*1)(path)
    rc=rm.RmRegisterResources(h.value,1,files,0,None,0,None)
    if rc:raise RuntimeError(f"RegisterResources {rc}")
    need=wintypes.UINT(0)
    count=wintypes.UINT(0)
    reason=wintypes.DWORD()
    rc=rm.RmGetList(h.value,ctypes.byref(need),ctypes.byref(count),None,ctypes.byref(reason))
    print(f"RM_GETLIST count={need.value} status={rc} reboot={reason.value}")
    if rc==234:
        arr=(INFO*need.value)()
        count=wintypes.UINT(need.value)
        rc=rm.RmGetList(h.value,ctypes.byref(need),ctypes.byref(count),arr,ctypes.byref(reason))
        print("RM_FINAL",rc,"COUNT",count.value)
        for i in range(count.value):
            x=arr[i]
            print(f"LOCKER pid={x.process.pid} app={x.app!r} service={x.service!r} type={x.type} status={x.status} restartable={x.restartable}")
finally:
    rm.RmEndSession(h.value)
