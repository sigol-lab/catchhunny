"""Read-only local guide check in a disposable headless Chromium profile."""
import argparse
import html
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CHECK = """
<script>
window.addEventListener("load",()=>{
 const $=id=>document.getElementById(id);
 let seen=0;
 function test(x,name){if(!x)throw new Error(name);seen++}
 function click(key){document.querySelector(key).click()}
 function search(q){
  $("query").value=q;$("query").dispatchEvent(new Event("input",{bubbles:true}));
 }
 function fit(){
  test(document.documentElement.scrollWidth<=innerWidth+1,"root overflow");
  test(![...document.querySelectorAll(".row, header, .panel, .intro, .tags, .route")].some(x=>x.scrollWidth>x.clientWidth+2),"content overflow");
 }
 try {
  test($("online")&&!$("online").hidden&&$("duo").hidden&&$("solo").hidden,"online first");
  test($("online").textContent.includes("Catch-hunny-3.0.exe")&&$("solo").textContent.includes("Catch-hunny-3.0-Solo.exe"),"both launchers");
  click("[data-mode=duo]");
  test(!$("duo").hidden&&$("solo").hidden&&$("online").hidden,"duo instructions");
  test(document.images[0].naturalWidth===1920,"cover photo");
  test($("counter").textContent.includes("15개"),"new list");
  test(innerWidth===Number(window.frameElement.width),"unexpected viewport");
  fit();
  click("[data-mode=solo]");
  test($("duo").hidden&&!$("solo").hidden,"switch mode");
  fit();
  search("보리 ㅍㅇㄴ");
  test($("counter").textContent.includes("총 1개")&&$("m52"),"initial consonants");
  click("#m52");
  search("65번지");
  click("#m65");
  fit();
  test($("estimate").textContent.includes("9,480"),"sum");
  search("동물 구조");
  click("#m56");
  test($("live").textContent.includes("두 개"),"two choices");
  click("[data-group=mine]");
  test(document.querySelectorAll("article").length===2,"only two");
  click("#m52");click("#m65");
  test(!$("empty").hidden,"empty after deletion");
  click("#reset");
  test($("counter").textContent.includes("61개"),"all list");
  const seenIds=new Set();
  for(let k=0;k<11;k++){
   fit();
   for(const el of document.querySelectorAll("article button"))seenIds.add(el.id);
   if(k<10)click("#next");
  }
  test(seenIds.size===61&&!seenIds.has("m41")&&!seenIds.has("m43")&&$("next").disabled,"all pages");
  $("sort").value="quick";$("sort").dispatchEvent(new Event("change"));
  test($("prev").disabled,"sort first page");
  $("sort").value="pay";$("sort").dispatchEvent(new Event("change"));
  test(document.querySelector("article button").id==="m65","top base pay");
  search("이 주소는 없어요");test(!$("empty").hidden,"missing");
  search("신규");test($("counter").textContent.includes("15개"),"new keyword");
  search("기본초성없음<svg>");test(!document.querySelector(".list svg"),"render safe");
  click("#reset");$("sort").value="street";click("[data-group=new]");
  click("[data-mode=online]");
  test(!$("online").hidden&&$("duo").hidden&&$("solo").hidden,"return to online");
  $("live").textContent="실수해도 괜찮아요. 보너스 목표 시간을 넘겨도 기본 보수는 전액 받아요.";
  document.activeElement.blur();document.documentElement.style.scrollBehavior="auto";
  if(window.parent.location.hash==="#jobs"){
   search("ㅍㅇㄴ");click("#m52");click("article summary");$("jobs").scrollIntoView();
  } else {window.scrollTo(0,0)}
  document.body.setAttribute("data-check","ok-"+seen);
 }catch(e){document.body.setAttribute("data-check","fail-"+seen+"-"+e.message)}
});
</script>
"""


def run(engine, root, width, height, show_jobs, screenshots):
    shot = "guide" + str(width) + ("-jobs" if show_jobs else "")
    cmd = [str(engine), "--headless", "--disable-background-networking", "--disable-component-update",
           "--disable-sync", "--disable-gpu", "--no-first-run", "--no-default-browser-check",
           "--disable-smooth-scrolling", "--disable-extensions", "--disable-breakpad", "--disable-crash-reporter",
           "--user-data-dir=" + str(root / "profile"), f"--window-size={width},{height}",
           "--force-device-scale-factor=1", "--virtual-time-budget=3000", "--dump-dom"]
    if screenshots:
        cmd.append("--screenshot=" + str(ROOT / ".tests" / (shot + ".png")))
    # New desktop Chromium has a minimum window size even in headless
    # mode. A fixed iframe makes the tested CSS viewport exact.
    frame = '<!doctype html><meta charset="utf-8"><body style="margin:0;overflow:hidden"><iframe style="border:0" width="' + str(width) + '" height="' + str(height) + '" srcdoc="' + html.escape((root / "inner.html").read_text(encoding="utf8")) + '"></iframe><script>window.onload=()=>{document.body.setAttribute("data-check",document.querySelector("iframe").contentDocument.body.dataset.check)}</script></body>'
    (root / "index.html").write_text(frame, encoding="utf8")
    cmd.append((root / "index.html").as_uri() + ("#jobs" if show_jobs else ""))
    data = subprocess.run(cmd, cwd=root, capture_output=True, timeout=75, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    markup = data.stdout.decode("utf8", "replace")
    check = re.search(r'<body [^>]*data-check="([^"]+)"', markup)
    if data.returncode or not check:
        raise RuntimeError((data.returncode, data.stderr[-600:].decode("utf8", "replace")))
    if not check[1].startswith("ok-"):
        raise RuntimeError((width, check[1]))
    print("PASS", shot, check[1], "61 jobs, search, budget and layouts", flush=True)


def main(engine, shots, source=ROOT):
    with tempfile.TemporaryDirectory(dir=ROOT / ".tests", prefix="guide-") as folder:
        temp = Path(folder)
        (temp / "docs").mkdir()
        for name in ("duck-cove-20.jpg", "crossing-20.jpg"):
            shutil.copyfile(source / "docs" / name, temp / "docs" / name)
        page = (source / "FIRST_DAY.html").read_text(encoding="utf8")
        (temp / "inner.html").write_text(page.replace("</body>", CHECK + "</body>").replace('scroll-behavior:smooth','scroll-behavior:auto'), encoding="utf8")
        for spec in [(1280, 860, False), (390, 844, True), (320, 760, False), (768, 980, True)]:
            run(engine, temp, *spec, shots)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("browser", type=Path)
    cli.add_argument("--screenshots", action="store_true")
    cli.add_argument("--package", type=Path, default=ROOT, help="Read the guide and images from an unpacked build")
    options = cli.parse_args()
    main(options.browser.resolve(strict=True), options.screenshots, options.package.resolve(strict=True))
