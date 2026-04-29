// Meta Control Client — drawer JS.
// Plain ES2017. No jQuery, no Turbo, no Stimulus.
// See 01_design.md §3.8.
(function () {
  "use strict";

  function $(sel, root) { return (root || document).querySelector(sel); }

  function open(drawer) {
    if (!drawer) return;
    drawer.setAttribute("aria-hidden", "false");
    loadBody(drawer);
  }

  function close(drawer) {
    if (!drawer) return;
    drawer.setAttribute("aria-hidden", "true");
  }

  function loadBody(drawer) {
    var body = $("[data-mc-drawer-body]", drawer);
    if (!body || body.dataset.mcLoaded === "true") return;

    var url = body.dataset.mcDrawerUrl;
    var ctx;
    try { ctx = JSON.parse(body.dataset.mcContext || "{}"); }
    catch (_e) { ctx = {}; }

    var qs = new URLSearchParams({
      host_path:            ctx.host_path || "",
      host_controller_path: ctx.host_controller_path || "",
      host_action:          ctx.host_action || ""
    });

    fetch(url + "?" + qs.toString(), {
      credentials: "same-origin",
      headers:     { "Accept": "text/html" }
    })
      .then(function (r) { return r.text(); })
      .then(function (html) {
        body.innerHTML        = html;
        body.dataset.mcLoaded = "true";
        drawer.dispatchEvent(new CustomEvent("mc:drawer:loaded"));
      })
      .catch(function (err) {
        body.innerHTML = "<p class='mc-drawer-error'>Could not load Meta Control.</p>";
        if (window.console) console.error("[MC]", err);
      });
  }

  document.addEventListener("click", function (event) {
    if (event.target.closest("[data-mc-trigger]")) {
      open($("[data-mc-drawer]"));
    } else if (event.target.closest("[data-mc-close]")) {
      close($("[data-mc-drawer]"));
    }
  });
})();
