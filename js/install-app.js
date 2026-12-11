(() => {
  const panel = document.getElementById("download-panel");
  const openDownloads = document.getElementById("open-downloads");
  const installButton = document.getElementById("install-app");
  const pcHelp = document.getElementById("install-pc-help");
  const pcStatus = document.getElementById("install-pc-status");
  let installPrompt;

  openDownloads.addEventListener("click", () => panel.showModal());

  window.addEventListener("beforeinstallprompt", event => {
    event.preventDefault();
    installPrompt = event;
  });

  installButton.addEventListener("click", async () => {
    if (!installPrompt) {
      pcHelp.hidden = false;
      return;
    }

    const prompt = installPrompt;
    installPrompt = null;
    try {
      await prompt.prompt();
    } catch {
      pcHelp.hidden = false;
    }
  });

  function showInstalled() {
    installPrompt = null;
    installButton.disabled = true;
    pcHelp.hidden = true;
    pcStatus.hidden = false;
  }

  window.addEventListener("appinstalled", showInstalled);
  if (window.matchMedia("(display-mode: standalone)").matches) showInstalled();
})();
