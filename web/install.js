window.offlineStatus = 'Offline play unavailable in this browser';

async function prepareOffline() {
  if (!('serviceWorker' in navigator)) return;
  window.offlineStatus = 'Preparing offline play…';
  try {
    const registration = await navigator.serviceWorker.register('./offline.js', {
      updateViaCache: 'none'
    });
    if (!registration.active && registration.installing) {
      const worker = registration.installing;
      worker.addEventListener('statechange', () => {
        if (worker.state === 'redundant' && !registration.active) {
          window.offlineStatus = 'Reconnect and reload to finish setup';
        }
      });
    }
    await navigator.serviceWorker.ready;
    window.offlineStatus = 'Ready offline';
    if (navigator.storage?.persist && (navigator.standalone ||
        matchMedia('(display-mode: standalone)').matches)) {
      navigator.storage.persist().catch(() => {});
    }
  } catch {
    window.offlineStatus = 'Reconnect and reload to finish setup';
  }
}

function exportGame(data) {
  const link = document.createElement('a');
  link.href = URL.createObjectURL(new Blob([data], {type:'application/json'}));
  link.download = 'Sudoaptku-' + new Date().toISOString().slice(0,10) + '.json';
  document.body.append(link);
  link.click();
  link.remove();
  setTimeout(() => URL.revokeObjectURL(link.href), 60000);
}

function importGame() {
  return new Promise((resolve, reject) => {
    const input = document.createElement('input');
    input.type = 'file';
    input.accept = '.json,application/json';
    input.oncancel = () => resolve(null);
    input.onchange = () => {
      const file = input.files[0];
      if (!file) return resolve(null);
      if (file.size >= 600000) return reject(new Error('Backup too large'));
      resolve(file.text());
    };
    input.click();
  });
}
