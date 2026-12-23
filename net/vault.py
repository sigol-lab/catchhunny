"""Optional Windows session storage. No passwords, no argv tokens, no save files."""
import ctypes as ct
import re
import sys
from ctypes import wintypes as wt

TARGET = "CatchHunny/Online/0.20"


class Credential(ct.Structure):
    _fields_ = [('flags', wt.DWORD), ('kind', wt.DWORD), ('target', wt.LPWSTR),
                ('comment', wt.LPWSTR), ('written', wt.FILETIME),
                ('size', wt.DWORD), ('blob', ct.c_void_p), ('persist', wt.DWORD),
                ('count', wt.DWORD), ('attributes', ct.c_void_p), ('alias', wt.LPWSTR),
                ('username', wt.LPWSTR)]


def perform(operation, arg, target=TARGET):
    api = ct.WinDLL('Advapi32.dll', use_last_error=True)
    cred_ptr = ct.POINTER(Credential)
    api.CredReadW.argtypes = (wt.LPCWSTR, wt.DWORD, wt.DWORD, ct.POINTER(cred_ptr))
    api.CredWriteW.argtypes = (cred_ptr, wt.DWORD)
    api.CredDeleteW.argtypes = (wt.LPCWSTR, wt.DWORD, wt.DWORD)
    api.CredFree.argtypes = (ct.c_void_p,)
    api.CredFree.restype = None
    if operation == "read":
        ptr = cred_ptr()
        if not api.CredReadW(target, 1, 0, ct.byref(ptr)):
            return "-"
        try:
            if ptr.contents.size == 64:
                token = ct.string_at(ptr.contents.blob, 64).decode("ascii")
                if re.fullmatch("[a-f0-9]{64}", token):
                    return token
        finally:
            api.CredFree(ptr)
    elif operation == "save" and re.fullmatch("[a-f0-9]{64}",arg):
        blob = ct.create_string_buffer(arg.encode("ascii"))
        data = Credential(kind=1, target=target, size=64,
                          blob=ct.cast(blob, ct.c_void_p), persist=2, username="Catch hunny")
        if api.CredWriteW(ct.byref(data), 0):
            return "ok"
    elif operation == "clear":
        if api.CredDeleteW(target, 1, 0) or ct.get_last_error()==1168:
            return "ok"
    return "-"


if __name__ == "__main__":
    try:
        cmd, _, value = sys.stdin.readline(100).strip().partition(" ")
        target = TARGET+"/test" if "--isolated-test" in sys.argv else TARGET
        print(perform(cmd, value, target), flush=True)
    except (ValueError, OSError, AttributeError):
        print("-", flush=True)
