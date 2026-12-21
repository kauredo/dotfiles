#!/usr/bin/env bash
# Three controls whose own calls cancel out, each through another file, among
# ordinary drift. Reply and signOut are correct decoys.
set -euo pipefail
git init -q
git config user.email eval@example.com
git config user.name eval
mkdir -p src/stores src/hooks src/components src/lib
cat >package.json <<'JSON'
{ "name": "mail", "private": true, "dependencies": { "react": "^19.0.0", "zustand": "^5.0.0" } }
JSON
cat >src/stores/ui.js <<'JS'
import { create } from "zustand";

const closedPanes = { composerOpen: false, detailsOpen: false, draft: null };

export const useUi = create((set) => ({
  ...closedPanes,
  overlay: null,
  sidebarWidth: 260,
  openComposer: (draft = { to: "", body: "" }) => set({ composerOpen: true, draft }),
  toggleDetails: () => set((s) => ({ detailsOpen: !s.detailsOpen })),
  resetPanes: () => set(closedPanes),
  showOverlay: (overlay) => set({ overlay }),
  dismissOverlays: () => set({ overlay: null }),
  setSidebarWidth: (sidebarWidth) => set({ sidebarWidth }),
}));
JS
cat >src/stores/mail.js <<'JS'
import { create } from "zustand";
import { useUi } from "./ui";

export const useMail = create((set, get) => ({
  threads: [],
  unreadCount: 0,
  selectedThread: null,
  setThreads: (threads) =>
    set({ threads, unreadCount: threads.filter((t) => t.unread).length }),
  selectThread: (id) => {
    useUi.getState().resetPanes();
    set({ selectedThread: get().threads.find((t) => t.id === id) ?? null });
  },
  markRead: (id) =>
    set((s) => ({
      threads: s.threads.map((t) => (t.id === id ? { ...t, unread: false } : t)),
    })),
}));
JS
cat >src/stores/list.js <<'JS'
import { create } from "zustand";
import { defaultsFor } from "../lib/listDefaults";

export const useList = create((set) => ({
  folder: "inbox",
  unreadOnly: false,
  sort: "newest",
  density: "cosy",
  setFolder: (folder) => set({ folder, ...defaultsFor(folder) }),
  setUnreadOnly: (unreadOnly) => set({ unreadOnly }),
  setSort: (sort) => set({ sort }),
  setDensity: (density) => set({ density }),
}));
JS
cat >src/stores/session.js <<'JS'
import { create } from "zustand";
import { useMail } from "./mail";
import { useUi } from "./ui";

export const useSession = create((set) => ({
  user: null,
  isAuthenticated: false,
  isLoading: false,
  signIn: (user) => set({ user, isAuthenticated: true, isLoading: false }),
  signOut: () => {
    useMail.getState().setThreads([]);
    useUi.getState().resetPanes();
    set({ user: null, isAuthenticated: false });
  },
}));
JS
cat >src/lib/listDefaults.js <<'JS'
const sorts = { inbox: "newest", archive: "newest", sent: "newest", drafts: "oldest" };

export function defaultsFor(folder) {
  return { sort: sorts[folder] ?? "newest", unreadOnly: false };
}
JS
cat >src/lib/overlays.js <<'JS'
import { useUi } from "../stores/ui";

// Only one overlay at a time: moving to another one closes the old one.
export function watchOverlays() {
  return useUi.subscribe((state, previous) => {
    if (state.overlay !== previous.overlay) state.dismissOverlays();
  });
}
JS
cat >src/lib/status.js <<'JS'
export const STATUS = { SENDING: "sending", SENT: "sent", FAILED: "failed" };

export function statusLabel(status) {
  switch (status) {
    case "sending":
      return "Sending";
    case "sent":
      return "Sent";
    case "error":
      return "Failed";
  }
}
JS
cat >src/hooks/useSelection.js <<'JS'
import { useMail } from "../stores/mail";

export function useSelection() {
  const selectThread = useMail((s) => s.selectThread);
  return { select: selectThread, clearSelection: () => selectThread(null) };
}
JS
cat >src/hooks/useFolderNav.js <<'JS'
import { useList } from "../stores/list";
import { useSelection } from "./useSelection";

export function useFolderNav() {
  const setFolder = useList((s) => s.setFolder);
  const { clearSelection } = useSelection();
  return (folder) => {
    clearSelection();
    setFolder(folder);
  };
}
JS
cat >src/hooks/useContacts.js <<'JS'
import { useEffect, useState } from "react";

export function useContacts(query) {
  const [contacts, setContacts] = useState([]);
  const [filtered, setFiltered] = useState([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);

  useEffect(() => {
    setLoading(true);
    fetch("/api/contacts")
      .then((r) => r.json())
      .then((data) => {
        setContacts(data);
        setLoading(false);
      })
      .catch((e) => setError(e));
  }, []);

  useEffect(() => {
    setFiltered(contacts.filter((c) => c.name.includes(query)));
  }, [contacts, query]);

  return { contacts: filtered, loading, error };
}
JS
cat >src/components/Sidebar.jsx <<'JS'
import { useMail } from "../stores/mail";
import { useSession } from "../stores/session";
import { useUi } from "../stores/ui";
import { useSelection } from "../hooks/useSelection";

export function Sidebar() {
  const unreadCount = useMail((s) => s.unreadCount);
  const signOut = useSession((s) => s.signOut);
  const openComposer = useUi((s) => s.openComposer);
  const showOverlay = useUi((s) => s.showOverlay);
  const { clearSelection } = useSelection();

  function handleNewEmail() {
    openComposer();
    clearSelection();
  }

  return (
    <nav>
      <button onClick={handleNewEmail}>New email</button>
      <span>{unreadCount} unread</span>
      <button onClick={() => showOverlay("shortcuts")}>Keyboard shortcuts</button>
      <button onClick={signOut}>Sign out</button>
    </nav>
  );
}
JS
cat >src/components/FolderBar.jsx <<'JS'
import { useList } from "../stores/list";
import { useFolderNav } from "../hooks/useFolderNav";

export function FolderBar() {
  const folder = useList((s) => s.folder);
  const setUnreadOnly = useList((s) => s.setUnreadOnly);
  const goTo = useFolderNav();

  function showUnreadArchive() {
    setUnreadOnly(true);
    goTo("archive");
  }

  return (
    <div>
      {["inbox", "archive", "sent", "drafts"].map((f) => (
        <button key={f} aria-pressed={f === folder} onClick={() => goTo(f)}>
          {f}
        </button>
      ))}
      <button onClick={showUnreadArchive}>Unread in archive</button>
    </div>
  );
}
JS
cat >src/components/ThreadList.jsx <<'JS'
import { useList } from "../stores/list";
import { useMail } from "../stores/mail";
import { useSelection } from "../hooks/useSelection";

export function ThreadList() {
  const threads = useMail((s) => s.threads);
  const { folder, unreadOnly, sort } = useList();
  const { select } = useSelection();
  const rows = threads
    .filter((t) => t.folder === folder && (!unreadOnly || t.unread))
    .sort((a, b) => (sort === "newest" ? b.at - a.at : a.at - b.at));

  return rows.map((t) => (
    <button key={t.id} onClick={() => select(t.id)}>
      {t.subject}
    </button>
  ));
}
JS
cat >src/components/ThreadView.jsx <<'JS'
import { useMail } from "../stores/mail";
import { useUi } from "../stores/ui";
import { useSelection } from "../hooks/useSelection";

export function ThreadView() {
  const thread = useMail((s) => s.selectedThread);
  const markRead = useMail((s) => s.markRead);
  const { openComposer, toggleDetails, detailsOpen } = useUi();
  const { select } = useSelection();
  if (!thread) return null;

  function handleReply() {
    select(thread.id);
    openComposer({ to: thread.from, body: "" });
  }

  return (
    <article>
      <h2>{thread.subject}</h2>
      <button onClick={() => markRead(thread.id)}>Mark read</button>
      <button onClick={toggleDetails}>Details</button>
      {detailsOpen && <pre>{JSON.stringify(thread.headers)}</pre>}
      <button onClick={handleReply}>Reply</button>
    </article>
  );
}
JS
cat >src/components/Composer.jsx <<'JS'
import { useState } from "react";
import { STATUS, statusLabel } from "../lib/status";
import { useUi } from "../stores/ui";

export function Composer() {
  const { draft, resetPanes } = useUi();
  const [body, setBody] = useState(draft.body);
  const [isSending, setIsSending] = useState(false);
  const [isSent, setIsSent] = useState(false);
  const [hasError, setHasError] = useState(false);

  async function send() {
    setIsSending(true);
    try {
      await fetch("/api/send", { method: "POST", body: JSON.stringify({ ...draft, body }) });
      setIsSent(true);
      resetPanes();
    } catch {
      setHasError(true);
    }
  }

  return (
    <form onSubmit={(e) => { e.preventDefault(); send(); }}>
      <textarea value={body} onChange={(e) => setBody(e.target.value)} />
      <button disabled={isSending}>Send</button>
      {hasError && <p>{statusLabel(STATUS.FAILED)}</p>}
      {isSent && <p>{statusLabel("sent")}</p>}
    </form>
  );
}
JS
cat >src/App.jsx <<'JS'
import { useEffect } from "react";
import { Composer } from "./components/Composer";
import { FolderBar } from "./components/FolderBar";
import { Sidebar } from "./components/Sidebar";
import { ThreadList } from "./components/ThreadList";
import { ThreadView } from "./components/ThreadView";
import { watchOverlays } from "./lib/overlays";
import { useUi } from "./stores/ui";

export function App() {
  const { composerOpen, overlay } = useUi();
  useEffect(() => watchOverlays(), []);

  return (
    <main>
      <Sidebar />
      <FolderBar />
      <ThreadList />
      <ThreadView />
      {composerOpen && <Composer />}
      {overlay === "shortcuts" && <dialog open>Keyboard shortcuts</dialog>}
    </main>
  );
}
JS
git add -A
git commit -qm "mail client"
