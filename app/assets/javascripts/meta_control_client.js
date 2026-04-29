// Meta Control Client — drawer JS.
// Plain ES2017. No jQuery, no Turbo, no Stimulus.
// See 01_design.md §3.8.
(function () {
  "use strict";

  function $(sel, root) { return (root || document).querySelector(sel); }

  // The drawer body comes from MC and has no host CSRF token. Read the
  // host's <meta name="csrf-token"> and append it as a hidden input on
  // any <form> in the freshly-loaded body. Non-fatal if absent (e.g.
  // host has CSRF disabled).
  function injectCsrfTokens(root) {
    var meta = document.querySelector('meta[name="csrf-token"]');
    if (!meta) return;
    var token = meta.getAttribute("content");
    var forms = root.querySelectorAll("form");
    for (var i = 0; i < forms.length; i++) {
      var form = forms[i];
      if (form.querySelector('input[name="authenticity_token"]')) continue;
      var input = document.createElement("input");
      input.type  = "hidden";
      input.name  = "authenticity_token";
      input.value = token;
      form.appendChild(input);
    }
  }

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
        injectCsrfTokens(body);
        bindFormSubmits(body);
        body.dataset.mcLoaded = "true";
        drawer.dispatchEvent(new CustomEvent("mc:drawer:loaded"));
      })
      .catch(function (err) {
        body.innerHTML = "<p class='mc-drawer-error'>Could not load Meta Control.</p>";
        if (window.console) console.error("[MC]", err);
      });
  }

  // Intercept form submissions in the drawer body so a successful
  // submit doesn't navigate the page to the JSON response. Posts via
  // fetch, then swaps the form section for a thanks message.
  function bindFormSubmits(root) {
    var forms = root.querySelectorAll("form");
    for (var i = 0; i < forms.length; i++) {
      forms[i].addEventListener("submit", handleFormSubmit);
    }
  }

  function handleFormSubmit(event) {
    event.preventDefault();
    var form    = event.currentTarget;
    var submit  = form.querySelector('button[type="submit"], input[type="submit"]');
    var section = form.closest(".mc-drawer-section") || form.parentNode;

    if (submit) submit.disabled = true;

    fetch(form.action, {
      method:      "POST",
      body:        new FormData(form),
      credentials: "same-origin",
      headers:     { "Accept": "application/json" }
    })
      .then(function (r) {
        if (!r.ok) throw new Error("HTTP " + r.status);
        return r.json().catch(function () { return {}; });
      })
      .then(function () {
        section.innerHTML =
          '<p class="mc-drawer-thanks">Thanks — your feedback was sent.</p>';
      })
      .catch(function (err) {
        if (submit) submit.disabled = false;
        var note = form.querySelector(".mc-drawer-error") ||
                   form.appendChild(document.createElement("p"));
        note.className   = "mc-drawer-error";
        note.textContent = "Could not send feedback. Please try again.";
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
