import json, subprocess, sys
C = json.load(open("/tmp/storeart/vid/caps.json"))
SEG, X = 3.9, 0.5
for lang, rows in C.items():
    n = len(rows); ins = []; fc = []
    for i, (clip, ss, *_ ) in enumerate(rows):
        ins += ["-ss", str(ss), "-t", str(SEG), "-i", f"/tmp/storeart/clips/{lang}/{clip}.mp4", "-loop", "1", "-t", str(SEG), "-i", f"/tmp/storeart/vid/cap_{lang}_{i}.png"]
        # slow push-in on the footage, caption fading in over it
        fc.append(f"[{2*i}:v]fps=30,scale=886:1920,setsar=1,scale=w='886*(1+0.012*t)':h='1920*(1+0.012*t)':eval=frame,crop=886:1920,format=yuv420p[v{i}];"
                  f"[{2*i+1}:v]fps=30,format=rgba,fade=t=in:st=0.35:d=0.6:alpha=1[c{i}];[v{i}][c{i}]overlay=0:0:format=auto,format=yuv420p,trim=duration={SEG},setpts=PTS-STARTPTS[s{i}]")
    cur = "s0"
    for i in range(1, n):
        fc.append(f"[{cur}][s{i}]xfade=transition=fade:duration={X}:offset={i*(SEG-X):.3f}[x{i}]"); cur = f"x{i}"
    total = n*SEG - (n-1)*X
    fc.append(f"[{cur}]fade=t=in:st=0:d=0.4,fade=t=out:st={total-0.4:.3f}:d=0.4[v]")
    out = f"/mnt/project-files/store-art/creative-assets/app-preview-{lang}-886x1920.mp4"
    cmd = ["ffmpeg", "-y", "-loglevel", "error", *ins, "-f", "lavfi", "-t", f"{total:.3f}", "-i", "anullsrc=r=44100:cl=stereo",
           "-filter_complex", ";".join(fc), "-map", "[v]", "-map", f"{2*n}:a", "-c:v", "libx264", "-profile:v", "high", "-level", "4.0", "-pix_fmt", "yuv420p",
           "-r", "30", "-b:v", "10M", "-maxrate", "12M", "-bufsize", "20M", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", "-t", f"{total:.3f}", out]
    subprocess.run(cmd, check=True); print(lang, total, out)
