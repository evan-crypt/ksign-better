//
//  WiFiPage.swift
//  Ksign
//

enum WiFiPage {
	static let html = #"""
	<!doctype html>
	<html lang="en">
	<head>
	<meta charset="utf-8">
	<meta name="viewport" content="width=device-width, initial-scale=1">
	<title>Send to Ksign</title>
	<style>
	:root { color-scheme: light dark; --bg: #fdf3f9; --card: #fff; --text: #2b1b3d; --soft: #7a6a8c; --line: #e6d5ea; --tint: #b8327f; --on: #fff; --bad: #b3261e; }
	@media (prefers-color-scheme: dark) { :root { --bg: #17101f; --card: #231a2e; --text: #f6ecfb; --soft: #b7a6c8; --line: #43344f; --tint: #ff9ccb; --on: #2b1024; --bad: #ff8a80; } }
	* { box-sizing: border-box; }
	body { margin: 0; min-height: 100vh; display: grid; place-items: center; padding: 24px 16px; background: var(--bg); color: var(--text); font: 16px/1.5 system-ui, sans-serif; }
	main { width: 100%; max-width: 520px; }
	h1 { margin: 0 0 4px; font-size: 30px; letter-spacing: -.02em; }
	p { margin: 0 0 20px; color: var(--soft); }
	form, #drop { background: var(--card); border: 1px solid var(--line); border-radius: 20px; padding: 24px; }
	label { display: block; margin-bottom: 8px; font-weight: 600; }
	input[type=text] { width: 100%; padding: 12px; border: 1px solid var(--line); border-radius: 12px; background: transparent; color: inherit; font: 600 26px ui-monospace, monospace; letter-spacing: .3em; text-align: center; }
	button { margin-top: 14px; width: 100%; padding: 13px; border: 0; border-radius: 12px; background: var(--tint); color: var(--on); font: 600 16px system-ui, sans-serif; cursor: pointer; }
	#drop { border: 2px dashed var(--line); text-align: center; padding: 40px 24px; }
	#drop.over { border-color: var(--tint); }
	#drop b { display: block; font-size: 19px; }
	#error { min-height: 24px; margin: 10px 0 0; color: var(--bad); }
	:focus-visible { outline: 3px solid var(--tint); outline-offset: 2px; }
	ul { list-style: none; margin: 16px 0 0; padding: 0; }
	li { padding: 12px 4px; border-bottom: 1px solid var(--line); }
	.row { display: flex; gap: 12px; justify-content: space-between; }
	.name { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
	.state { flex: none; color: var(--soft); font-variant-numeric: tabular-nums; }
	progress { width: 100%; height: 6px; accent-color: var(--tint); }
	[hidden] { display: none !important; }
	</style>
	</head>
	<body>
	<main>
	<h1>Send to Ksign</h1>
	<p>Keep Ksign open on your phone while files are sending.</p>
	<form id="login">
	<label for="code">Code shown on your phone</label>
	<input id="code" type="text" inputmode="numeric" autocomplete="off" maxlength="6" required autofocus>
	<button>Connect</button>
	<div id="error" role="alert"></div>
	</form>
	<section id="send" hidden>
	<div id="drop">
	<b>Drop files here</b>
	IPA, TIPA, dylib, deb or anything else
	<input id="files" type="file" multiple hidden>
	<button type="button" id="pick">Choose Files</button>
	</div>
	<ul id="list" aria-live="polite"></ul>
	</section>
	</main>
	<script>
	const $ = id => document.getElementById(id);
	const queue = [];
	let code = "", busy = false;

	$("login").onsubmit = async event => {
	  event.preventDefault();
	  code = $("code").value.trim();
	  $("error").textContent = "";
	  try {
	    const reply = await fetch("/check", { method: "POST", headers: { "X-Code": code } });
	    if (!reply.ok) { $("error").textContent = "That code didn't match. Check your phone."; return; }
	    $("login").hidden = true;
	    $("send").hidden = false;
	    $("pick").focus();
	  } catch { $("error").textContent = "Can't reach Ksign. Is it still open?"; }
	};

	$("pick").onclick = () => $("files").click();
	$("files").onchange = () => { add($("files").files); $("files").value = ""; };
	addEventListener("dragover", event => { event.preventDefault(); $("drop").classList.add("over"); });
	addEventListener("dragleave", event => { if (!event.relatedTarget) $("drop").classList.remove("over"); });
	addEventListener("drop", event => {
	  event.preventDefault();
	  $("drop").classList.remove("over");
	  if (!$("send").hidden) add(event.dataTransfer.files);
	});
	addEventListener("beforeunload", event => { if (busy) event.preventDefault(); });

	function add(files) {
	  for (const file of files) {
	    const item = document.createElement("li"), row = document.createElement("div");
	    const name = document.createElement("span"), state = document.createElement("span");
	    const bar = document.createElement("progress");
	    row.className = "row"; name.className = "name"; state.className = "state";
	    name.textContent = file.name; state.textContent = "Waiting";
	    bar.max = 1; bar.value = 0; bar.setAttribute("aria-label", file.name);
	    row.append(name, state); item.append(row, bar); $("list").prepend(item);
	    queue.push({ file, state, bar });
	  }
	  next();
	}

	function next() {
	  if (busy || !queue.length) return;
	  busy = true;
	  const { file, state, bar } = queue.shift();
	  const request = new XMLHttpRequest();
	  const end = text => { state.textContent = text; busy = false; next(); };
	  request.open("PUT", "/upload?name=" + encodeURIComponent(file.name));
	  request.setRequestHeader("X-Code", code);
	  request.upload.onprogress = event => {
	    if (!event.lengthComputable) return;
	    bar.value = event.loaded / event.total;
	    state.textContent = Math.floor(bar.value * 100) + "%";
	  };
	  request.onload = () => {
	    if (request.status === 200) { bar.value = 1; end("Sent"); }
	    else if (request.status === 403) end("Code changed, reload");
	    else end("Failed");
	  };
	  request.onerror = () => end("Failed");
	  request.send(file);
	}
	</script>
	</body>
	</html>
	"""#
}
