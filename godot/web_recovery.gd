extends RefCounted
## Turns Godot's blocking "WebGL context lost, please reload the page" alert into an
## in-page overlay that reloads the game. The engine cannot rebuild a lost GL context,
## so a reload is the only recovery; the overlay just makes it automatic and readable.

const SCRIPT := """
(function () {
	if (window.__stickPowersRecovery) {
		return;
	}
	window.__stickPowersRecovery = true;
	const KEY = 'stickpowers-ctx-lost';
	let shown = false;

	function show(again) {
		if (shown) {
			return;
		}
		shown = true;
		const box = document.createElement('div');
		box.style.cssText = 'position:fixed;inset:0;z-index:9999;display:flex;flex-direction:column;' +
			'align-items:center;justify-content:center;gap:16px;padding:24px;text-align:center;' +
			'background:#0e1220;color:#dff3ff;font-family:Arial,Helvetica,sans-serif;';
		box.innerHTML =
			'<h1 style="margin:0;font-size:26px;letter-spacing:3px;color:#5aebff">GRAPHICS RESTART</h1>' +
			'<p style="margin:0;max-width:540px;line-height:1.5">The browser dropped the ' +
			'graphics context for this page. That happens after a GPU reset, when the device ' +
			'runs low on memory, or when too many game tabs are open.</p>' +
			(again
				? '<p style="margin:0;max-width:540px;line-height:1.4;color:#ffd166">It dropped ' +
					'twice in a row. Close other tabs or enable hardware acceleration, then reload.</p>'
				: '<p style="margin:0;color:#9fb3c8">Reloading the game...</p>') +
			'<button style="font:inherit;font-size:15px;padding:10px 28px;border-radius:6px;' +
			'border:2px solid #5aebff;background:#12303a;color:#5aebff;cursor:pointer" ' +
			'onclick="location.reload()">RELOAD</button>';
		document.body.appendChild(box);
		if (!again) {
			setTimeout(function () { location.reload(); }, 1500);
		}
	}

	const nativeAlert = window.alert;
	window.alert = function (message) {
		if (typeof message === 'string' && message.toLowerCase().indexOf('context lost') !== -1) {
			show(false);
			return;
		}
		return nativeAlert.apply(window, arguments);
	};

	window.addEventListener('webglcontextlost', function (event) {
		event.preventDefault();
		let previous = 0;
		try {
			previous = parseInt(sessionStorage.getItem(KEY) || '0', 10) || 0;
			sessionStorage.setItem(KEY, String(Date.now()));
		} catch (err) {
			previous = 0;
		}
		show(previous > 0 && Date.now() - previous < 20000);
	}, true);
}());
"""


static func install() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval(SCRIPT, true)
