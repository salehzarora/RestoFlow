// Tiny Dashboard bridge. No model/runtime/worker loads until explicit processing.
(() => {
  const base = new URL('./bridge.mjs', document.currentScript.src);
  const editorUrl = new URL('./guided-editor.mjs', document.currentScript.src);
  let module;
  let pendingOwner;
  let cancelledOwner;
  let editSession;
  window.bizbotProductCutout = {
    async process(bytes, mimeType, progress, owner) {
      if (pendingOwner || editSession) throw new Error('Another product image is being processed');
      pendingOwner = owner;
      cancelledOwner = undefined;
      try {
        module ??= await import(base.href);
        if (cancelledOwner === owner) throw new Error('Cancelled');
        return await module.process(bytes, mimeType, progress, owner);
      } finally { pendingOwner = undefined; }
    },
    cancel(owner) {
      if (pendingOwner === owner) cancelledOwner = owner;
      if (editSession?.owner === owner) editSession.controller.abort();
      module?.cancel(owner);
    },
  };
  window.bizbotEditProductCutout = async (original, candidate, locale, owner) => {
    if (pendingOwner || editSession) throw new Error('Another product image is being processed');
    const controller = new AbortController();
    editSession = { owner, controller };
    try {
      const editor = await import(editorUrl.href);
      if (controller.signal.aborted) return null;
      return await editor.editProductCutout(original, candidate, locale, controller.signal);
    } finally {
      editSession = undefined;
    }
  };
})();
