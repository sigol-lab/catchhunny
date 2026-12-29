"""Real two-process, two-account Supabase test. Opt-in, requires disposable accounts."""
import os
import sys
import subprocess
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def pair(godot,handles,password,swap,create=False,internet=False,extra=()):
    project=Path(os.environ.get('CH_TEST_PROJECT',ROOT)).resolve()
    script=str(ROOT/'tests/cloud_pair.gd') if project!=ROOT else 'res://tests/cloud_pair.gd'
    if "--old-client" in extra:
        # Standalone driver keeps the 1.2 runtime and its project untouched.
        script=str(Path(__file__).with_name("refuse_legacy.gd").resolve())
    with tempfile.TemporaryDirectory(prefix="ch-cloud-") as temp:
        path=Path(temp)
        invite=path/"code"
        procs=[]
        logs=[]
        try:
            for n,role in enumerate(("host","guest")):
                log=path/(role+".log")
                logs.append(log)
                cmd=[str(godot).replace('_console.exe','.exe'),"--headless","--path",str(project),"--log-file",str(log),"--script",script,
                     "--","--test-accounts","--"+role,*extra]
                if create: cmd+=["--create"]
                if swap: cmd+=["--swap"]
                if internet: cmd+=["--internet"]
                env=dict(os.environ,CH_TEST_INVITE=str(invite),CH_TEST_HANDLE=handles[n^int(swap)],CH_TEST_PASSWORD=password)
                procs.append(subprocess.Popen(cmd,cwd=project,env=env,creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0),
                                              stdout=subprocess.DEVNULL))
                if n==0:
                    start=time.monotonic()
                    while not invite.is_file() or invite.stat().st_size<24:
                        if procs[0].poll() is not None or time.monotonic()-start>36:
                            raise RuntimeError(f"host not ready {procs[0].poll()}")
                        time.sleep(.12)
            start=time.monotonic()
            while any(p.poll() is None for p in procs):
                if time.monotonic()-start>(230 if "--delivery" in extra or "--valley" in extra else 180 if "--props" in extra else 160 if "--rejoin" in extra else 95) or any(p.poll() not in (None,0) for p in procs):
                    raise RuntimeError("pair stopped")
                time.sleep(.2)
            if any(p.returncode for p in procs):
                raise RuntimeError("client failed")
            if list(path.glob('*.json')):
                raise RuntimeError("unexpected offline file")
        finally:
            for p in procs:
                if p.poll() is None:
                    p.terminate()
                    p.wait(8)
            failed=False
            for log in logs:
                if not log.exists(): continue
                s=log.read_text('utf8',errors='replace')
                need_closet = "--wardrobe" in extra
                need_rejoin = need_closet and "--rejoin" in extra and "--legacy-closet" not in extra
                if ('ERROR:' in s or 'FAIL' in s or 'PASS cloud client clean shutdown' not in s
                    or ('--old-client' in extra and 'PASS obsolete pair stayed out' not in s)
                    or ('--old-backend' in extra and 'PASS refused old store' not in s)
                    or ('--preferences-only' in extra and 'PASS private capture key' not in s)
                    or (need_closet and 'PASS personal wardrobe and peer meshes' not in s)
                    or (need_rejoin and 'PASS wardrobe reconnect' not in s)):
                    failed=True
                    # Keep engine locations when the local DB runner filters
                    # the logs. Never print environment variables or tickets.
                    for row in s.splitlines():
                        location = row.strip()
                        if (location.startswith(("at: ", "[", "GDScript backtrace"))
                                and ("res://" in location or "tests/cloud_pair.gd" in location)):
                            print("QA stack", location[:230], flush=True)
                    print(s[-1600:],flush=True)
                else:
                    print(*(x for x in s.splitlines() if x.startswith(("PASS","Driver trace "))),sep='\n',flush=True)
            if failed:
                raise RuntimeError('cloud test failed')


if __name__=="__main__":
    crew=os.environ["CH_TEST_CREW"].split(",")
    password=os.environ.pop("CH_TEST_PASSWORD")
    # The dealer test opens a third session after a free repaint.
    for reverse in [False,True]:
        pair(sys.argv[1],crew,password,reverse,"--create" in sys.argv and not reverse,
             "--internet" in sys.argv,[a for a in sys.argv[2:] if a not in ("--create","--internet")])
    if "--wardrobe" in sys.argv and "--rejoin" in sys.argv and "--legacy-closet" not in sys.argv:
        # Re-open the original seats in new processes, with no dressing action.
        pair(sys.argv[1],crew,password,False,False,"--internet" in sys.argv,["--wardrobe","--check-outfits"])
    if "--valley" in sys.argv:
        pair(sys.argv[1],crew,password,False,False,False,["--valley","--read-town"])
    if "--starlight" in sys.argv:
        pair(sys.argv[1],crew,password,False,False,False,["--starlight","--read-town"])
    if "--island" in sys.argv:
        pair(sys.argv[1],crew,password,False,False,"--internet" in sys.argv,["--island","--check-house"])
    if "--dealer" in sys.argv:
        pair(sys.argv[1],crew,password,False,False,"--internet" in sys.argv,["--dealer","--check-colors"])
