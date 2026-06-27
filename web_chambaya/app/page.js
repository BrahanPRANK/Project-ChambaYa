"use client";

import Script from "next/script";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  Bell,
  Briefcase,
  Check,
  ChevronRight,
  Edit3,
  LogOut,
  MessageCircle,
  Plus,
  Search,
  ShieldCheck,
  Star,
  User,
  Users,
  X,
} from "lucide-react";

const API_BASE = process.env.NEXT_PUBLIC_API_BASE_URL || "http://localhost:4000/api";
const GOOGLE_CLIENT_ID = process.env.NEXT_PUBLIC_GOOGLE_CLIENT_ID || "";
const SESSION_KEY = "chambaya_web_session";

const navItems = [
  { key: "jobs", label: "Trabajos", icon: Briefcase },
  { key: "providers", label: "Proveedores", icon: Users },
  { key: "messages", label: "Mensajes", icon: MessageCircle },
  { key: "alerts", label: "Avisos", icon: Bell },
  { key: "profile", label: "Perfil", icon: User },
];

const urgencyLabel = {
  LOW: "Flexible",
  MEDIUM: "Normal",
  HIGH: "Urgente",
};

function avatar(user, size = "h-11 w-11") {
  if (user?.profilePicture) {
    return <img src={user.profilePicture} alt="" className={`${size} rounded-md object-cover`} />;
  }

  return (
    <div className={`${size} grid place-items-center rounded-md bg-brand-100 font-semibold text-brand-700`}>
      {(user?.name || "U").slice(0, 1).toUpperCase()}
    </div>
  );
}

function money(value) {
  if (!value) return "Precio a tratar";
  return `S/ ${Number(value).toLocaleString("es-PE", { maximumFractionDigits: 0 })}`;
}

function formatDate(value) {
  if (!value) return "";
  return new Intl.DateTimeFormat("es-PE", { day: "2-digit", month: "short", hour: "2-digit", minute: "2-digit" }).format(
    new Date(value)
  );
}

function getApiError(error) {
  return error?.message || "No se pudo completar la accion";
}

async function parseResponse(response) {
  if (response.status === 204) return null;
  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    throw new Error(payload?.message || payload?.error || `Error ${response.status}`);
  }
  return payload?.data ?? payload;
}

function Field({ label, children }) {
  return (
    <label className="grid gap-1.5 text-sm font-medium text-slate-700">
      <span>{label}</span>
      {children}
    </label>
  );
}

function Modal({ title, children, onClose }) {
  return (
    <div className="fixed inset-0 z-50 grid place-items-center bg-slate-950/45 p-4">
      <div className="max-h-[92vh] w-full max-w-3xl overflow-hidden rounded-md bg-white shadow-soft">
        <div className="flex items-center justify-between border-b border-slate-100 px-5 py-4">
          <h2 className="text-lg font-semibold text-slate-950">{title}</h2>
          <button className="rounded-md p-2 text-slate-500 hover:bg-slate-100" onClick={onClose} type="button">
            <X size={18} />
          </button>
        </div>
        <div className="max-h-[78vh] overflow-y-auto p-5 thin-scrollbar">{children}</div>
      </div>
    </div>
  );
}

function SplashScreen() {
  return (
    <main className="grid min-h-screen place-items-center overflow-hidden bg-canvas px-6">
      <div className="absolute inset-0 bg-[radial-gradient(circle_at_20%_20%,rgba(10,102,194,0.16),transparent_28%),radial-gradient(circle_at_80%_30%,rgba(31,122,90,0.12),transparent_24%)]" />
      <section className="relative grid justify-items-center gap-6 text-center animate-soft-rise">
        <div className="grid h-20 w-20 place-items-center rounded-2xl bg-brand-500 text-3xl font-black text-white shadow-soft">
          CY
        </div>
        <div>
          <h1 className="text-4xl font-black tracking-normal text-slate-950">ChambaYa</h1>
          <p className="mt-2 text-sm font-semibold text-slate-500">Conectando trabajos, proveedores y confianza.</p>
        </div>
        <div className="h-1.5 w-56 overflow-hidden rounded-full bg-slate-200">
          <div className="h-full w-1/2 rounded-full bg-brand-500 animate-loading-bar" />
        </div>
      </section>
    </main>
  );
}

export default function ChambaYaWeb() {
  const [session, setSession] = useState(null);
  const [booting, setBooting] = useState(true);
  const [authMode, setAuthMode] = useState("login");
  const [authForm, setAuthForm] = useState({ name: "", email: "", password: "" });
  const [me, setMe] = useState(null);
  const [view, setView] = useState("jobs");
  const [loading, setLoading] = useState(false);
  const [toast, setToast] = useState(null);
  const [modal, setModal] = useState(null);
  const [search, setSearch] = useState("");
  const [districts, setDistricts] = useState([]);
  const [professions, setProfessions] = useState([]);
  const [jobs, setJobs] = useState([]);
  const [providers, setProviders] = useState([]);
  const [notifications, setNotifications] = useState([]);
  const [conversations, setConversations] = useState([]);
  const [activeConversation, setActiveConversation] = useState(null);
  const [messages, setMessages] = useState([]);
  const [chatText, setChatText] = useState("");
  const [adminData, setAdminData] = useState({ users: [], verifications: [], reports: [] });
  const googleRef = useRef(null);

  useEffect(() => {
    const timer = window.setTimeout(() => setBooting(false), 1200);
    return () => window.clearTimeout(timer);
  }, []);

  const isAdmin = Boolean(me?.adminProfile);

  const notify = useCallback((message, type = "ok") => {
    setToast({ message, type });
    window.setTimeout(() => setToast(null), 3600);
  }, []);

  const saveSession = useCallback((nextSession) => {
    setSession(nextSession);
    if (nextSession) localStorage.setItem(SESSION_KEY, JSON.stringify(nextSession));
    else localStorage.removeItem(SESSION_KEY);
  }, []);

  const refreshSession = useCallback(async () => {
    const stored = localStorage.getItem(SESSION_KEY);
    const current = stored ? JSON.parse(stored) : session;
    if (!current?.refreshToken) {
      saveSession(null);
      throw new Error("Tu sesión venció. Inicia sesión nuevamente.");
    }

    const response = await fetch(`${API_BASE}/auth/refresh`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ refreshToken: current.refreshToken }),
    });
    const nextSession = await parseResponse(response);
    saveSession(nextSession);
    return nextSession;
  }, [saveSession, session]);

  const api = useCallback(
    async (path, options = {}) => {
      const request = (token) =>
        fetch(`${API_BASE}${path}`, {
          ...options,
          headers: {
            "Content-Type": "application/json",
            ...(token ? { Authorization: `Bearer ${token}` } : {}),
            ...(options.headers || {}),
          },
        });

      let response = await request(session?.accessToken);
      if (response.status === 401 && session?.refreshToken) {
        const nextSession = await refreshSession();
        response = await request(nextSession.accessToken);
      }
      return parseResponse(response);
    },
    [refreshSession, session?.accessToken, session?.refreshToken]
  );

  const uploadImage = useCallback(
    async (path, file) => {
      if (!file) return null;
      const request = (token) => {
        const formData = new FormData();
        formData.append("image", file);
        return fetch(`${API_BASE}${path}`, {
          method: "POST",
          headers: {
            ...(token ? { Authorization: `Bearer ${token}` } : {}),
          },
          body: formData,
        });
      };

      let response = await request(session?.accessToken);
      if (response.status === 401 && session?.refreshToken) {
        const nextSession = await refreshSession();
        response = await request(nextSession.accessToken);
      }
      return parseResponse(response);
    },
    [refreshSession, session?.accessToken, session?.refreshToken]
  );

  const refreshMe = useCallback(async () => {
    if (!session?.accessToken) return;
    const data = await api("/users/me");
    setMe(data);
  }, [api, session?.accessToken]);

  const loadCatalogs = useCallback(async () => {
    const [districtData, professionData] = await Promise.all([
      fetch(`${API_BASE}/catalog/districts`).then(parseResponse),
      fetch(`${API_BASE}/catalog/professions`).then(parseResponse),
    ]);
    setDistricts(districtData || []);
    setProfessions(professionData || []);
  }, []);

  const loadJobs = useCallback(async () => {
    const query = new URLSearchParams({ limit: "30" });
    if (search.trim()) query.set("search", search.trim());
    const data = session?.accessToken
      ? await api(`/work-posts?${query}`)
      : await fetch(`${API_BASE}/work-posts?${query}`).then(parseResponse);
    setJobs(data || []);
  }, [api, search, session?.accessToken]);

  const loadProviders = useCallback(async () => {
    const query = new URLSearchParams({ limit: "30" });
    if (search.trim()) query.set("search", search.trim());
    const data = await fetch(`${API_BASE}/users/providers?${query}`).then(parseResponse);
    setProviders(data || []);
  }, [search]);

  const loadNotifications = useCallback(async () => {
    if (!session?.accessToken) return;
    const data = await api("/notifications?limit=40");
    setNotifications(data || []);
  }, [api, session?.accessToken]);

  const loadConversations = useCallback(async () => {
    if (!session?.accessToken) return;
    const data = await api("/conversations");
    setConversations(data || []);
  }, [api, session?.accessToken]);

  const loadAdmin = useCallback(async () => {
    if (!isAdmin) return;
    const [users, verifications, reports] = await Promise.allSettled([
      api("/admin/users?limit=20"),
      api("/verifications/admin/pending"),
      api("/reports?limit=20"),
    ]);
    setAdminData({
      users: users.status === "fulfilled" ? users.value || [] : [],
      verifications: verifications.status === "fulfilled" ? verifications.value || [] : [],
      reports: reports.status === "fulfilled" ? reports.value || [] : [],
    });
  }, [api, isAdmin]);

  useEffect(() => {
    const stored = localStorage.getItem(SESSION_KEY);
    if (stored) {
      try {
        setSession(JSON.parse(stored));
      } catch {
        localStorage.removeItem(SESSION_KEY);
      }
    }
    loadCatalogs().catch((error) => notify(getApiError(error), "error"));
  }, [loadCatalogs, notify]);

  useEffect(() => {
    if (session?.accessToken) {
      refreshMe().catch((error) => notify(getApiError(error), "error"));
      loadNotifications().catch(() => {});
      loadConversations().catch(() => {});
    }
  }, [session?.accessToken, refreshMe, loadNotifications, loadConversations, notify]);

  useEffect(() => {
    const timer = window.setTimeout(() => {
      if (view === "jobs") loadJobs().catch((error) => notify(getApiError(error), "error"));
      if (view === "providers") loadProviders().catch((error) => notify(getApiError(error), "error"));
    }, 280);
    return () => window.clearTimeout(timer);
  }, [view, search, loadJobs, loadProviders, notify]);

  useEffect(() => {
    if (view === "alerts") loadNotifications().catch(() => {});
    if (view === "messages") loadConversations().catch(() => {});
    if (view === "admin") loadAdmin().catch((error) => notify(getApiError(error), "error"));
  }, [view, loadNotifications, loadConversations, loadAdmin, notify]);

  useEffect(() => {
    if (!activeConversation) return undefined;
    const load = () =>
      api(`/conversations/${activeConversation.id}/messages?limit=50`)
        .then((data) => setMessages(data || []))
        .catch(() => {});
    load();
    const timer = window.setInterval(load, 1500);
    return () => window.clearInterval(timer);
  }, [activeConversation, api]);

  const renderGoogle = useCallback(() => {
    if (!GOOGLE_CLIENT_ID || !window.google || !googleRef.current) return;
    window.google.accounts.id.initialize({
      client_id: GOOGLE_CLIENT_ID,
      callback: async (response) => {
        try {
          setLoading(true);
          const data = await fetch(`${API_BASE}/auth/google`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ idToken: response.credential }),
          }).then(parseResponse);
          saveSession(data);
          notify("Sesion iniciada con Google");
        } catch (error) {
          notify(getApiError(error), "error");
        } finally {
          setLoading(false);
        }
      },
    });
    window.google.accounts.id.renderButton(googleRef.current, {
      theme: "outline",
      size: "large",
      width: 320,
      text: "continue_with",
    });
  }, [notify, saveSession]);

  const handleAuth = async (event) => {
    event.preventDefault();
    try {
      setLoading(true);
      const endpoint = authMode === "login" ? "/auth/login" : "/auth/register";
      const body =
        authMode === "login"
          ? { email: authForm.email, password: authForm.password }
          : { name: authForm.name, email: authForm.email, password: authForm.password };
      const data = await fetch(`${API_BASE}${endpoint}`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(body),
      }).then(parseResponse);
      saveSession(data);
      notify(authMode === "login" ? "Bienvenido de nuevo" : "Cuenta creada correctamente");
    } catch (error) {
      notify(getApiError(error), "error");
    } finally {
      setLoading(false);
    }
  };

  const logout = async () => {
    try {
      if (session?.refreshToken) {
        await api("/auth/logout", { method: "POST", body: JSON.stringify({ refreshToken: session.refreshToken }) });
      }
    } catch {}
    saveSession(null);
    setMe(null);
    setView("jobs");
  };

  const createJob = async (event) => {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    const budgetValue = form.get("budget");
    try {
      setLoading(true);
      const imageFile = form.get("imageFile");
      const uploaded = imageFile?.size ? await uploadImage("/uploads/work-posts", imageFile) : null;
      const imageUrl = uploaded?.imageUrl || form.get("imageUrl");
      await api("/work-posts", {
        method: "POST",
        body: JSON.stringify({
          title: form.get("title"),
          description: form.get("description"),
          budget: budgetValue ? Number(budgetValue) : null,
          urgency: form.get("urgency"),
          districtId: form.get("districtId") || null,
          professionIds: Array.from(form.getAll("professionIds")).filter(Boolean),
          images: imageUrl
            ? [
                {
                  url: imageUrl,
                  cloudinaryPublicId: uploaded?.cloudinaryPublicId,
                },
              ]
            : [],
        }),
      });
      setModal(null);
      notify("Trabajo publicado");
      loadJobs();
    } catch (error) {
      notify(getApiError(error), "error");
    } finally {
      setLoading(false);
    }
  };

  const updateProfile = async (event) => {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    try {
      setLoading(true);
      const profileFile = form.get("profileFile");
      const uploaded = profileFile?.size ? await uploadImage("/uploads/profile", profileFile) : null;
      const data = await api("/users/me", {
        method: "PATCH",
        body: JSON.stringify({
          name: form.get("name"),
          description: form.get("description") || null,
          yearsExperience: form.get("yearsExperience") ? Number(form.get("yearsExperience")) : null,
          districtId: form.get("districtId") || null,
          mainProfessionId: form.get("mainProfessionId") || null,
          availability: form.get("availability"),
          profilePicture: uploaded?.imageUrl || form.get("profilePicture") || null,
          secondaryProfessionIds: Array.from(form.getAll("secondaryProfessionIds")).filter(Boolean),
        }),
      });
      setMe(data);
      notify("Perfil actualizado");
    } catch (error) {
      notify(getApiError(error), "error");
    } finally {
      setLoading(false);
    }
  };

  const createProviderPost = async (event) => {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    try {
      setLoading(true);
      const imageFile = form.get("imageFile");
      const uploaded = imageFile?.size ? await uploadImage("/uploads/provider-posts", imageFile) : null;
      const imageUrl = uploaded?.imageUrl || form.get("imageUrl");
      await api("/provider-posts", {
        method: "POST",
        body: JSON.stringify({
          description: form.get("description"),
          images: imageUrl
            ? [
                {
                  url: imageUrl,
                  cloudinaryPublicId: uploaded?.cloudinaryPublicId,
                },
              ]
            : [],
        }),
      });
      setModal(null);
      notify("Publicacion guardada");
      refreshMe();
    } catch (error) {
      notify(getApiError(error), "error");
    } finally {
      setLoading(false);
    }
  };

  const contactUser = async (userId) => {
    try {
      const conversation = await api("/conversations/direct", {
        method: "POST",
        body: JSON.stringify({ userId }),
      });
      setView("messages");
      setActiveConversation(conversation);
      notify("Chat abierto");
    } catch (error) {
      notify(getApiError(error), "error");
    }
  };

  const applyJob = async (jobId) => {
    try {
      await api(`/applications/work-posts/${jobId}`, { method: "POST" });
      notify("Postulacion enviada");
    } catch (error) {
      notify(getApiError(error), "error");
    }
  };

  const sendMessage = async (event) => {
    event.preventDefault();
    if (!chatText.trim() || !activeConversation) return;
    try {
      await api(`/conversations/${activeConversation.id}/messages`, {
        method: "POST",
        body: JSON.stringify({ type: "TEXT", content: chatText.trim() }),
      });
      setChatText("");
      const data = await api(`/conversations/${activeConversation.id}/messages?limit=50`);
      setMessages(data || []);
      loadConversations();
    } catch (error) {
      notify(getApiError(error), "error");
    }
  };

  const sendMessageImage = async (file) => {
    if (!file || !activeConversation) return;
    try {
      setLoading(true);
      const uploaded = await uploadImage("/uploads/messages", file);
      await api(`/conversations/${activeConversation.id}/messages`, {
        method: "POST",
        body: JSON.stringify({
          type: "IMAGE",
          imageUrl: uploaded.imageUrl,
          cloudinaryPublicId: uploaded.cloudinaryPublicId,
        }),
      });
      const data = await api(`/conversations/${activeConversation.id}/messages?limit=50`);
      setMessages(data || []);
      loadConversations();
    } catch (error) {
      notify(getApiError(error), "error");
    } finally {
      setLoading(false);
    }
  };

  const otherParticipant = useCallback(
    (conversation) => conversation?.participants?.find((item) => item.user?.id !== me?.id)?.user,
    [me?.id]
  );

  const unreadCount = useMemo(() => notifications.filter((item) => !item.isRead).length, [notifications]);

  if (booting) {
    return <SplashScreen />;
  }

  if (!session?.accessToken) {
    return (
      <main className="min-h-screen bg-canvas">
        <Script src="https://accounts.google.com/gsi/client" strategy="afterInteractive" onLoad={renderGoogle} />
        <section className="mx-auto grid min-h-screen max-w-6xl items-center gap-8 px-4 py-8 lg:grid-cols-[1.1fr_0.9fr]">
          <div className="space-y-6">
            <div className="inline-flex rounded-md bg-white px-3 py-2 text-sm font-semibold text-brand-700 shadow-sm">
              ChambaYa Web
            </div>
            <div className="space-y-4">
              <h1 className="max-w-xl text-4xl font-bold tracking-normal text-slate-950 sm:text-5xl">
                Trabajos y proveedores de Arequipa en una sola vista.
              </h1>
              <p className="max-w-xl text-lg text-slate-600">
                Esta version web acompana la app movil: puedes publicar, buscar, chatear y revisar avisos. La activacion
                premium se mantiene en celular.
              </p>
            </div>
            <div className="grid max-w-xl gap-3 sm:grid-cols-3">
              {["Busqueda flexible", "Chat directo", "Avisos internos"].map((item) => (
                <div key={item} className="rounded-md border border-slate-200 bg-white p-4 text-sm font-medium text-slate-700">
                  {item}
                </div>
              ))}
            </div>
            <div className="hidden max-w-xl gap-3 rounded-xl border border-slate-200 bg-white/85 p-4 shadow-soft backdrop-blur md:grid">
              <div className="flex items-start gap-3 rounded-md bg-slate-50 p-3">
                <div className="grid h-10 w-10 place-items-center rounded-md bg-brand-100 font-bold text-brand-700">E</div>
                <div>
                  <div className="font-bold text-slate-950">Instalacion electrica urgente</div>
                  <div className="text-sm text-slate-500">Cerro Colorado · Precio a tratar</div>
                </div>
              </div>
              <div className="grid grid-cols-2 gap-3">
                <div className="rounded-md border border-slate-200 p-3">
                  <div className="text-sm font-bold text-slate-950">Proveedor verificado</div>
                  <div className="mt-1 text-xs text-slate-500">Electricista · Disponible</div>
                </div>
                <div className="rounded-md border border-brand-100 bg-brand-50 p-3">
                  <div className="text-sm font-bold text-brand-700">Nuevo mensaje</div>
                  <div className="mt-1 text-xs text-slate-500">Te respondieron una solicitud</div>
                </div>
              </div>
            </div>
          </div>

          <div className="rounded-md bg-white p-6 shadow-soft">
            <div className="mb-5 grid grid-cols-2 rounded-md bg-slate-100 p-1 text-sm font-semibold">
              <button
                className={`rounded-md px-3 py-2 ${authMode === "login" ? "bg-white text-brand-700 shadow-sm" : "text-slate-500"}`}
                onClick={() => setAuthMode("login")}
                type="button"
              >
                Iniciar sesion
              </button>
              <button
                className={`rounded-md px-3 py-2 ${authMode === "register" ? "bg-white text-brand-700 shadow-sm" : "text-slate-500"}`}
                onClick={() => setAuthMode("register")}
                type="button"
              >
                Crear cuenta
              </button>
            </div>

            <form className="grid gap-4" onSubmit={handleAuth}>
              {authMode === "register" && (
                <Field label="Nombre completo">
                  <input
                    className="rounded-md border border-slate-200 px-3 py-2 outline-none focus:border-brand-500"
                    value={authForm.name}
                    onChange={(event) => setAuthForm({ ...authForm, name: event.target.value })}
                    required
                  />
                </Field>
              )}
              <Field label="Correo">
                <input
                  className="rounded-md border border-slate-200 px-3 py-2 outline-none focus:border-brand-500"
                  type="email"
                  value={authForm.email}
                  onChange={(event) => setAuthForm({ ...authForm, email: event.target.value })}
                  required
                />
              </Field>
              <Field label="Contrasena">
                <input
                  className="rounded-md border border-slate-200 px-3 py-2 outline-none focus:border-brand-500"
                  type="password"
                  value={authForm.password}
                  onChange={(event) => setAuthForm({ ...authForm, password: event.target.value })}
                  required
                  minLength={6}
                />
              </Field>
              <button
                className="rounded-md bg-brand-500 px-4 py-3 font-semibold text-white hover:bg-brand-600 disabled:opacity-60"
                disabled={loading}
                type="submit"
              >
                {loading ? "Procesando..." : authMode === "login" ? "Entrar" : "Registrarme"}
              </button>
            </form>

            <div className="my-5 flex items-center gap-3 text-xs uppercase tracking-wide text-slate-400">
              <span className="h-px flex-1 bg-slate-200" />
              Google
              <span className="h-px flex-1 bg-slate-200" />
            </div>
            {GOOGLE_CLIENT_ID ? (
              <div className="grid place-items-center" ref={googleRef} />
            ) : (
              <div className="rounded-md border border-amber-200 bg-amber-50 p-3 text-sm text-amber-900">
                Agrega `NEXT_PUBLIC_GOOGLE_CLIENT_ID` en `.env.local` para mostrar el boton de Google.
              </div>
            )}
          </div>
        </section>
        {toast && <Toast toast={toast} />}
        {loading && <LoadingOverlay />}
      </main>
    );
  }

  return (
    <main className="min-h-screen bg-canvas">
      <Script src="https://accounts.google.com/gsi/client" strategy="afterInteractive" />
      <header className="sticky top-0 z-30 border-b border-slate-200 bg-white/95 backdrop-blur">
        <div className="mx-auto flex max-w-7xl items-center gap-3 px-4 py-3">
          <div className="rounded-md bg-brand-500 px-3 py-2 font-bold text-white">ChambaYa</div>
          <div className="relative hidden flex-1 sm:block">
            <Search className="pointer-events-none absolute left-3 top-2.5 text-slate-400" size={18} />
            <input
              className="w-full rounded-md border border-slate-200 bg-slate-50 py-2 pl-10 pr-3 outline-none focus:border-brand-500"
              placeholder={view === "providers" ? "Buscar electricista, carpintero, tecnico..." : "Buscar trabajos por oficio o detalle..."}
              value={search}
              onChange={(event) => setSearch(event.target.value)}
            />
          </div>
          <button className="relative rounded-md p-2 text-slate-600 hover:bg-slate-100" onClick={() => setView("alerts")} type="button">
            <Bell size={20} />
            {unreadCount > 0 && (
              <span className="absolute -right-1 -top-1 min-w-5 rounded-full bg-red-500 px-1.5 text-xs font-bold text-white">
                {unreadCount}
              </span>
            )}
          </button>
          <div className="hidden items-center gap-2 sm:flex">
            {avatar(me, "h-9 w-9")}
            <span className="max-w-32 truncate text-sm font-semibold">{me?.name}</span>
          </div>
          <button className="rounded-md p-2 text-slate-500 hover:bg-slate-100" onClick={logout} type="button">
            <LogOut size={20} />
          </button>
        </div>
      </header>

      <div className="mx-auto grid max-w-7xl gap-4 px-4 py-4 lg:grid-cols-[230px_1fr]">
        <aside className="h-max rounded-md border border-slate-200 bg-white p-2 shadow-sm">
          {[...navItems, ...(isAdmin ? [{ key: "admin", label: "Admin", icon: ShieldCheck }] : [])].map((item) => {
            const Icon = item.icon;
            return (
              <button
                key={item.key}
                className={`flex w-full items-center gap-3 rounded-md px-3 py-2.5 text-left text-sm font-semibold ${
                  view === item.key ? "bg-brand-50 text-brand-700" : "text-slate-600 hover:bg-slate-50"
                }`}
                onClick={() => setView(item.key)}
                type="button"
              >
                <Icon size={18} />
                {item.label}
              </button>
            );
          })}
          <div className="mt-3 rounded-md bg-slate-50 p-3 text-xs leading-5 text-slate-500">
            Premium y verificacion con foto se gestionan desde la app movil.
          </div>
        </aside>

        <section className="min-w-0">
          {view === "jobs" && (
            <JobsView
              jobs={jobs}
              me={me}
              onCreate={() => setModal("job")}
              onContact={contactUser}
              onApply={applyJob}
              onOpen={(job) => setModal({ type: "jobDetail", job })}
            />
          )}
          {view === "providers" && (
            <ProvidersView providers={providers} onContact={contactUser} onOpen={(provider) => setModal({ type: "provider", provider })} />
          )}
          {view === "messages" && (
            <MessagesView
              activeConversation={activeConversation}
              conversations={conversations}
              messages={messages}
              me={me}
              otherParticipant={otherParticipant}
              chatText={chatText}
              setChatText={setChatText}
              onSelect={setActiveConversation}
              onSend={sendMessage}
              onSendImage={sendMessageImage}
              onProfile={(userId) => setModal({ type: "profile", userId })}
            />
          )}
          {view === "alerts" && (
            <AlertsView
              notifications={notifications}
              onRead={async (id) => {
                await api(`/notifications/${id}/read`, { method: "PATCH" });
                loadNotifications();
              }}
              onReadAll={async () => {
                await api("/notifications/read-all", { method: "PATCH" });
                loadNotifications();
              }}
            />
          )}
          {view === "profile" && (
            <ProfileView
              me={me}
              districts={districts}
              professions={professions}
              onUpdate={updateProfile}
              onCreatePost={() => setModal("providerPost")}
              onOpenPost={(post) => setModal({ type: "providerPostDetail", post })}
            />
          )}
          {view === "admin" && isAdmin && (
            <AdminView
              data={adminData}
              onReview={async (id, status) => {
                await api(`/verifications/admin/${id}/review`, {
                  method: "PATCH",
                  body: JSON.stringify({ status }),
                });
                notify("Solicitud revisada");
                loadAdmin();
              }}
            />
          )}
        </section>
      </div>

      {modal === "job" && (
        <Modal title="Publicar trabajo" onClose={() => setModal(null)}>
          <JobForm districts={districts} professions={professions} onSubmit={createJob} />
        </Modal>
      )}
      {modal === "providerPost" && (
        <Modal title="Nuevo trabajo realizado" onClose={() => setModal(null)}>
          <ProviderPostForm onSubmit={createProviderPost} />
        </Modal>
      )}
      {modal?.type === "jobDetail" && (
        <Modal title={modal.job.title} onClose={() => setModal(null)}>
          <JobDetail job={modal.job} me={me} onApply={applyJob} onContact={contactUser} />
        </Modal>
      )}
      {modal?.type === "providerPostDetail" && (
        <Modal title="Trabajo realizado" onClose={() => setModal(null)}>
          <ProviderPostDetail post={modal.post} />
        </Modal>
      )}
      {modal?.type === "provider" && (
        <Modal title="Perfil del proveedor" onClose={() => setModal(null)}>
          <PublicProfile user={modal.provider} onContact={contactUser} onOpenPost={(post) => setModal({ type: "providerPostDetail", post })} />
        </Modal>
      )}
      {modal?.type === "profile" && (
        <ProfileLoader
          api={api}
          userId={modal.userId}
          onClose={() => setModal(null)}
          onContact={contactUser}
          onOpenPost={(post) => setModal({ type: "providerPostDetail", post })}
        />
      )}
      {toast && <Toast toast={toast} />}
      {loading && <LoadingOverlay />}
    </main>
  );
}

function LoadingOverlay() {
  return (
    <div className="fixed inset-0 z-[80] grid place-items-center bg-white/55 backdrop-blur-sm">
      <div className="grid justify-items-center gap-3 rounded-xl border border-slate-200 bg-white px-6 py-5 shadow-soft">
        <div className="h-10 w-10 animate-spin rounded-full border-4 border-brand-100 border-t-brand-500" />
        <div className="text-sm font-semibold text-slate-700">Preparando ChambaYa...</div>
      </div>
    </div>
  );
}

function Toast({ toast }) {
  return (
    <div
      className={`fixed bottom-4 right-4 z-[70] rounded-md px-4 py-3 text-sm font-semibold shadow-soft ${
        toast.type === "error" ? "bg-red-600 text-white" : "bg-slate-950 text-white"
      }`}
    >
      {toast.message}
    </div>
  );
}

function SectionTitle({ title, action }) {
  return (
    <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
      <h2 className="text-2xl font-bold text-slate-950">{title}</h2>
      {action}
    </div>
  );
}

function JobsView({ jobs, me, onCreate, onContact, onApply, onOpen }) {
  return (
    <div>
      <SectionTitle
        title="Trabajos disponibles"
        action={
          <button className="inline-flex items-center gap-2 rounded-md bg-brand-500 px-4 py-2 font-semibold text-white hover:bg-brand-600" onClick={onCreate} type="button">
            <Plus size={18} />
            Publicar
          </button>
        }
      />
      <div className="grid gap-4">
        {jobs.map((job) => (
          <article key={job.id} className="surface-hover overflow-hidden rounded-md border border-slate-200 bg-white shadow-sm">
            {job.images?.[0]?.imageUrl && <img src={job.images[0].imageUrl} alt="" className="h-52 w-full object-cover" />}
            <div className="p-5">
              <div className="mb-4 flex items-start justify-between gap-3">
                <div className="flex min-w-0 gap-3">
                  {avatar(job.client)}
                  <div>
                    <div className="font-semibold text-slate-950">{job.client?.name || "Cliente"}</div>
                    <div className="text-sm text-slate-500">
                      {job.district?.name || "Arequipa"} Â· {formatDate(job.createdAt)}
                    </div>
                  </div>
                </div>
                <span className="rounded-md bg-brand-50 px-2.5 py-1 text-sm font-bold text-brand-700">{money(job.budget)}</span>
              </div>
              <h3 className="text-xl font-bold text-slate-950">{job.title}</h3>
              <p className="mt-2 line-clamp-3 text-slate-600">{job.description}</p>
              <div className="mt-4 flex flex-wrap gap-2">
                <span className="rounded-md bg-slate-100 px-2.5 py-1 text-sm font-medium text-slate-700">{urgencyLabel[job.urgency] || job.urgency}</span>
                {job.professions?.map((item) => (
                  <span key={item.professionId} className="rounded-md bg-slate-100 px-2.5 py-1 text-sm font-medium text-slate-700">
                    {item.profession?.name}
                  </span>
                ))}
              </div>
              <div className="mt-5 flex flex-wrap gap-2 border-t border-slate-100 pt-4">
                <button className="rounded-md border border-slate-200 px-3 py-2 font-semibold text-slate-700 hover:bg-slate-50" onClick={() => onOpen(job)} type="button">
                  Ver detalle
                </button>
                {job.clientId !== me?.id && (
                  <>
                    <button className="rounded-md bg-brand-500 px-3 py-2 font-semibold text-white hover:bg-brand-600" onClick={() => onApply(job.id)} type="button">
                      Postular
                    </button>
                    <button className="rounded-md border border-slate-200 px-3 py-2 font-semibold text-slate-700 hover:bg-slate-50" onClick={() => onContact(job.clientId)} type="button">
                      Contactar
                    </button>
                  </>
                )}
              </div>
            </div>
          </article>
        ))}
        {jobs.length === 0 && <EmptyState text="No hay trabajos con ese filtro." />}
      </div>
    </div>
  );
}

function ProvidersView({ providers, onContact, onOpen }) {
  return (
    <div>
      <SectionTitle title="Proveedores" />
      <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
        {providers.map((provider) => (
          <article key={provider.id} className="surface-hover rounded-md border border-slate-200 bg-white p-4 shadow-sm">
            <div className="flex items-start gap-3">
              {avatar(provider, "h-14 w-14")}
              <div className="min-w-0 flex-1">
                <div className="flex items-center gap-2">
                  <h3 className="truncate font-bold text-slate-950">{provider.name}</h3>
                  {provider.isPremium && <ShieldCheck size={17} className="shrink-0 text-brand-500" />}
                </div>
                <p className="text-sm text-slate-500">{provider.mainProfession?.name || "Sin oficio principal"}</p>
                <p className="text-sm text-slate-500">{provider.district?.name || "Arequipa"}</p>
              </div>
            </div>
            <p className="mt-3 line-clamp-3 text-sm text-slate-600">{provider.description || "Aun no agrego una descripcion."}</p>
            <div className="mt-4 flex items-center gap-2 text-sm text-slate-600">
              <Star size={16} className="fill-amber-400 text-amber-400" />
              {Number(provider.averageRating || 0).toFixed(1)} Â· {provider.totalReviews || 0} calificaciones
            </div>
            <div className="mt-4 grid grid-cols-2 gap-2">
              <button className="rounded-md border border-slate-200 px-3 py-2 font-semibold hover:bg-slate-50" onClick={() => onOpen(provider)} type="button">
                Ver perfil
              </button>
              <button className="rounded-md bg-brand-500 px-3 py-2 font-semibold text-white hover:bg-brand-600" onClick={() => onContact(provider.id)} type="button">
                Chat
              </button>
            </div>
          </article>
        ))}
        {providers.length === 0 && <EmptyState text="No encontramos proveedores relacionados." />}
      </div>
    </div>
  );
}

function MessagesView({
  conversations,
  activeConversation,
  messages,
  me,
  otherParticipant,
  chatText,
  setChatText,
  onSelect,
  onSend,
  onSendImage,
  onProfile,
}) {
  const other = otherParticipant(activeConversation);
  return (
    <div className="grid h-[calc(100vh-150px)] min-h-[520px] max-h-[760px] overflow-hidden rounded-md border border-slate-200 bg-white shadow-sm lg:grid-cols-[330px_1fr]">
      <div className="min-h-0 border-r border-slate-100">
        <div className="border-b border-slate-100 p-4 font-bold">Mensajes</div>
        <div className="h-[calc(100%-57px)] overflow-y-auto thin-scrollbar">
          {conversations.map((conversation) => {
            const user = otherParticipant(conversation);
            return (
              <button
                key={conversation.id}
                className={`flex w-full items-center gap-3 border-b border-slate-100 p-4 text-left hover:bg-slate-50 ${
                  activeConversation?.id === conversation.id ? "bg-brand-50" : ""
                }`}
                onClick={() => onSelect(conversation)}
                type="button"
              >
                {avatar(user)}
                <div className="min-w-0 flex-1">
                  <div className="truncate font-semibold">{user?.name || "Usuario"}</div>
                  <div className="truncate text-sm text-slate-500">{conversation.messages?.[0]?.content || "Sin mensajes aun"}</div>
                </div>
                <ChevronRight size={16} className="text-slate-400" />
              </button>
            );
          })}
        </div>
      </div>
      <div className="flex min-h-0 flex-col">
        {activeConversation ? (
          <>
            <div className="flex items-center justify-between border-b border-slate-100 p-4">
              <button className="flex items-center gap-3 text-left" onClick={() => other?.id && onProfile(other.id)} type="button">
                {avatar(other)}
                <div>
                  <div className="font-bold">{other?.name || "Usuario"}</div>
                  <div className="text-sm text-slate-500">Ver perfil</div>
                </div>
              </button>
            </div>
            <div className="min-h-0 flex-1 space-y-3 overflow-y-auto bg-slate-50 p-4 thin-scrollbar">
              {messages.map((message) => (
                <div key={message.id} className={`flex ${message.senderId === me?.id ? "justify-end" : "justify-start"}`}>
                  <div
                    className={`max-w-[78%] rounded-md px-3 py-2 text-sm ${
                      message.senderId === me?.id ? "bg-brand-500 text-white" : "bg-white text-slate-800 shadow-sm"
                    }`}
                  >
                    {message.type === "IMAGE" && message.imageUrl ? (
                      <img src={message.imageUrl} alt="" className="max-h-72 rounded-md bg-white object-contain" />
                    ) : (
                      message.content
                    )}
                    <div className={`mt-1 text-[11px] ${message.senderId === me?.id ? "text-brand-100" : "text-slate-400"}`}>
                      {formatDate(message.createdAt)}
                    </div>
                  </div>
                </div>
              ))}
            </div>
            <form className="flex gap-2 border-t border-slate-100 p-3" onSubmit={onSend}>
              <label className="grid cursor-pointer place-items-center rounded-md border border-slate-200 px-3 text-slate-600 hover:bg-slate-50">
                <input
                  type="file"
                  accept="image/*"
                  className="sr-only"
                  onChange={(event) => {
                    const file = event.target.files?.[0];
                    event.target.value = "";
                    if (file) onSendImage(file);
                  }}
                />
                +
              </label>
              <input
                className="flex-1 rounded-md border border-slate-200 px-3 py-2 outline-none focus:border-brand-500"
                placeholder="Escribe un mensaje..."
                value={chatText}
                onChange={(event) => setChatText(event.target.value)}
              />
              <button className="rounded-md bg-brand-500 px-4 py-2 font-semibold text-white" type="submit">
                Enviar
              </button>
            </form>
          </>
        ) : (
          <EmptyState text="Selecciona una conversacion para empezar." />
        )}
      </div>
    </div>
  );
}

function AlertsView({ notifications, onRead, onReadAll }) {
  return (
    <div>
      <SectionTitle
        title="Avisos"
        action={
          <button className="rounded-md border border-slate-200 bg-white px-3 py-2 font-semibold text-slate-700 hover:bg-slate-50" onClick={onReadAll} type="button">
            Marcar todo leido
          </button>
        }
      />
      <div className="grid gap-3">
        {notifications.map((item) => (
          <article key={item.id} className={`rounded-md border p-4 shadow-sm ${item.isRead ? "border-slate-200 bg-white" : "border-brand-100 bg-brand-50"}`}>
            <div className="flex items-start justify-between gap-3">
              <div>
                <h3 className="font-bold text-slate-950">{item.title}</h3>
                <p className="mt-1 text-sm text-slate-600">{item.body || "Tienes una actualizacion en ChambaYa."}</p>
                <p className="mt-2 text-xs text-slate-400">{formatDate(item.createdAt)}</p>
              </div>
              {!item.isRead && (
                <button className="rounded-md bg-white p-2 text-brand-600 shadow-sm" onClick={() => onRead(item.id)} type="button">
                  <Check size={18} />
                </button>
              )}
            </div>
          </article>
        ))}
        {notifications.length === 0 && <EmptyState text="No tienes avisos por ahora." />}
      </div>
    </div>
  );
}

function ProfileView({ me, districts, professions, onUpdate, onCreatePost, onOpenPost }) {
  const initialSecondaryIds = useMemo(
    () =>
      (me?.secondaryProfessions || [])
        .map((item) => item.profession?.id || item.professionId)
        .filter(Boolean),
    [me?.secondaryProfessions]
  );
  const [secondaryQuery, setSecondaryQuery] = useState("");
  const [selectedSecondaryIds, setSelectedSecondaryIds] = useState(initialSecondaryIds);

  useEffect(() => {
    setSelectedSecondaryIds(initialSecondaryIds);
  }, [initialSecondaryIds]);

  const visibleSecondaryProfessions = professions.filter((profession, index) => {
    if (profession.id === me?.mainProfessionId) return false;
    const query = secondaryQuery.trim().toLowerCase();
    if (!query) return selectedSecondaryIds.includes(profession.id) || index < 16;
    return profession.name.toLowerCase().includes(query);
  });

  return (
    <div className="grid gap-4">
      <section className="overflow-hidden rounded-md border border-slate-200 bg-white shadow-sm">
        <div className="h-36 bg-gradient-to-r from-brand-500 via-sky-500 to-emerald-400" />
        <div className="-mt-10 px-5 pb-5">
          <div className="flex flex-wrap items-end justify-between gap-3">
            {avatar(me, "h-24 w-24")}
            <button className="inline-flex items-center gap-2 rounded-md bg-brand-500 px-4 py-2 font-semibold text-white" onClick={onCreatePost} type="button">
              <Plus size={18} />
              Trabajo realizado
            </button>
          </div>
          <div className="mt-3 flex flex-wrap items-center gap-2">
            <h2 className="text-2xl font-bold">{me?.name}</h2>
            {me?.isPremium && <ShieldCheck className="text-brand-500" size={22} />}
          </div>
          <p className="text-slate-600">{me?.mainProfession?.name || "Completa tu oficio principal"} Â· {me?.district?.name || "Arequipa"}</p>
          <p className="mt-3 max-w-3xl text-slate-700">{me?.description || "Agrega una descripcion para que otros usuarios sepan como trabajas."}</p>
        </div>
      </section>

      <section className="rounded-md border border-slate-200 bg-white p-5 shadow-sm">
        <h3 className="mb-4 text-lg font-bold">Editar perfil</h3>
        <form className="grid gap-4 md:grid-cols-2" onSubmit={onUpdate}>
          <Field label="Nombre">
            <input name="name" defaultValue={me?.name || ""} className="rounded-md border border-slate-200 px-3 py-2" required />
          </Field>
          <Field label="Foto por URL">
            <input name="profilePicture" defaultValue={me?.profilePicture || ""} className="rounded-md border border-slate-200 px-3 py-2" />
          </Field>
          <Field label="Subir foto de perfil">
            <input name="profileFile" type="file" accept="image/*" className="rounded-md border border-slate-200 px-3 py-2" />
          </Field>
          <Field label="Distrito">
            <select name="districtId" defaultValue={me?.districtId || ""} className="rounded-md border border-slate-200 px-3 py-2">
              <option value="">Arequipa general</option>
              {districts.map((district) => (
                <option key={district.id} value={district.id}>
                  {district.name}
                </option>
              ))}
            </select>
          </Field>
          <Field label="Oficio principal">
            <select name="mainProfessionId" defaultValue={me?.mainProfessionId || ""} className="rounded-md border border-slate-200 px-3 py-2">
              <option value="">Sin oficio</option>
              {professions.map((profession) => (
                <option key={profession.id} value={profession.id}>
                  {profession.name}
                </option>
              ))}
            </select>
          </Field>
          <Field label="Anos de experiencia">
            <input name="yearsExperience" type="number" min="0" defaultValue={me?.yearsExperience || 0} className="rounded-md border border-slate-200 px-3 py-2" />
          </Field>
          <Field label="Estado">
            <select name="availability" defaultValue={me?.availability || "AVAILABLE"} className="rounded-md border border-slate-200 px-3 py-2">
              <option value="AVAILABLE">Disponible</option>
              <option value="BUSY">Ocupado</option>
            </select>
          </Field>
          <div className="md:col-span-2">
            <Field label="Suboficios">
              <input
                className="rounded-md border border-slate-200 px-3 py-2"
                placeholder="Buscar suboficios..."
                value={secondaryQuery}
                onChange={(event) => setSecondaryQuery(event.target.value)}
              />
              <div className="mt-2 flex flex-wrap gap-2">
                {visibleSecondaryProfessions.map((profession) => {
                  const selected = selectedSecondaryIds.includes(profession.id);
                  return (
                    <label
                      key={profession.id}
                      className={`cursor-pointer rounded-full border px-3 py-1.5 text-sm font-semibold ${
                        selected
                          ? "border-brand-500 bg-brand-50 text-brand-700"
                          : "border-slate-200 bg-white text-slate-800"
                      }`}
                    >
                      <input
                        type="checkbox"
                        name="secondaryProfessionIds"
                        value={profession.id}
                        checked={selected}
                        onChange={(event) =>
                          setSelectedSecondaryIds((current) =>
                            event.target.checked
                              ? [...new Set([...current, profession.id])]
                              : current.filter((id) => id !== profession.id)
                          )
                        }
                        className="sr-only"
                      />
                      {profession.name}
                    </label>
                  );
                })}
              </div>
            </Field>
          </div>
          <div className="md:col-span-2">
            <Field label="Descripcion">
              <textarea name="description" defaultValue={me?.description || ""} rows={4} className="rounded-md border border-slate-200 px-3 py-2" />
            </Field>
          </div>
          <div className="md:col-span-2">
            <button className="inline-flex items-center gap-2 rounded-md bg-brand-500 px-4 py-2 font-semibold text-white" type="submit">
              <Edit3 size={18} />
              Guardar cambios
            </button>
          </div>
        </form>
      </section>

      <section className="rounded-md border border-slate-200 bg-white p-5 shadow-sm">
        <h3 className="mb-4 text-lg font-bold">Publicaciones en tu perfil</h3>
        <div className="grid gap-3 md:grid-cols-2">
          {(me?.providerPosts || []).map((post) => (
            <button key={post.id} className="surface-hover overflow-hidden rounded-md border border-slate-200 text-left" onClick={() => onOpenPost(post)} type="button">
              {post.images?.[0]?.imageUrl && <img src={post.images[0].imageUrl} alt="" className="h-44 w-full bg-slate-50 object-contain" />}
              <div className="p-4">
                <p className="line-clamp-3 text-slate-700">{post.description}</p>
                <p className="mt-2 text-sm text-slate-500">{post._count?.likes || 0} likes · {post._count?.comments || 0} comentarios · {formatDate(post.createdAt)}</p>
              </div>
            </button>
          ))}
          {(!me?.providerPosts || me.providerPosts.length === 0) && <EmptyState text="Aun no tienes trabajos realizados publicados." />}
        </div>
      </section>
    </div>
  );
}

function AdminView({ data, onReview }) {
  return (
    <div className="grid gap-4">
      <SectionTitle title="Panel admin" />
      <section className="rounded-md border border-slate-200 bg-white p-5 shadow-sm">
        <h3 className="mb-3 font-bold">Verificaciones pendientes</h3>
        <div className="grid gap-3">
          {data.verifications.map((request) => (
            <article key={request.id} className="grid gap-3 rounded-md border border-slate-200 p-3 md:grid-cols-[120px_1fr_auto]">
              <img src={request.selfieUrl} alt="" className="h-28 w-full rounded-md object-cover" />
              <div>
                <div className="font-bold">{request.user?.name}</div>
                <div className="text-sm text-slate-500">{request.user?.email}</div>
                <div className="mt-2 text-sm text-slate-600">{request.note || "Sin nota"}</div>
              </div>
              <div className="flex gap-2 md:flex-col">
                <button className="rounded-md bg-brand-500 px-3 py-2 font-semibold text-white" onClick={() => onReview(request.id, "APPROVED")} type="button">
                  Aprobar
                </button>
                <button className="rounded-md border border-red-200 px-3 py-2 font-semibold text-red-600" onClick={() => onReview(request.id, "REJECTED")} type="button">
                  Rechazar
                </button>
              </div>
            </article>
          ))}
          {data.verifications.length === 0 && <EmptyState text="No hay verificaciones pendientes." />}
        </div>
      </section>
      <section className="rounded-md border border-slate-200 bg-white p-5 shadow-sm">
        <h3 className="mb-3 font-bold">Usuarios recientes</h3>
        <div className="overflow-x-auto">
          <table className="w-full min-w-[620px] text-left text-sm">
            <thead className="text-slate-500">
              <tr>
                <th className="py-2">Nombre</th>
                <th>Correo</th>
                <th>Oficio</th>
                <th>Premium</th>
                <th>Estado</th>
              </tr>
            </thead>
            <tbody>
              {data.users.map((user) => (
                <tr key={user.id} className="border-t border-slate-100">
                  <td className="py-3 font-semibold">{user.name}</td>
                  <td>{user.email}</td>
                  <td>{user.mainProfession?.name || "-"}</td>
                  <td>{user.isPremium ? "Si" : "No"}</td>
                  <td>{user.isActive ? "Activo" : "Suspendido"}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}

function JobForm({ districts, professions, onSubmit }) {
  const [professionQuery, setProfessionQuery] = useState("");
  const [selectedProfessionIds, setSelectedProfessionIds] = useState([]);
  const visibleProfessions = professions.filter((profession, index) => {
    const query = professionQuery.trim().toLowerCase();
    if (!query) return selectedProfessionIds.includes(profession.id) || index < 16;
    return profession.name.toLowerCase().includes(query);
  });

  return (
    <form className="grid gap-4" onSubmit={onSubmit}>
      <Field label="Titulo">
        <input name="title" className="rounded-md border border-slate-200 px-3 py-2" required minLength={4} />
      </Field>
      <Field label="Descripcion">
        <textarea name="description" className="rounded-md border border-slate-200 px-3 py-2" rows={5} required minLength={10} />
      </Field>
      <div className="grid gap-4 md:grid-cols-2">
        <Field label="Presupuesto">
          <input name="budget" className="rounded-md border border-slate-200 px-3 py-2" type="number" min="1" placeholder="Dejalo vacio para precio a tratar" />
        </Field>
        <Field label="Urgencia">
          <select name="urgency" className="rounded-md border border-slate-200 px-3 py-2" defaultValue="MEDIUM">
            <option value="LOW">Flexible</option>
            <option value="MEDIUM">Normal</option>
            <option value="HIGH">Urgente</option>
          </select>
        </Field>
        <Field label="Distrito">
          <select name="districtId" className="rounded-md border border-slate-200 px-3 py-2" defaultValue="">
            <option value="">Arequipa general</option>
            {districts.map((district) => (
              <option key={district.id} value={district.id}>
                {district.name}
              </option>
            ))}
          </select>
        </Field>
      </div>
      <Field label="Oficios requeridos">
        <input
          className="rounded-md border border-slate-200 px-3 py-2"
          placeholder="Buscar electricista, drywall, limpieza..."
          value={professionQuery}
          onChange={(event) => setProfessionQuery(event.target.value)}
        />
        <div className="mt-2 flex flex-wrap gap-2">
          {visibleProfessions.map((profession) => {
            const selected = selectedProfessionIds.includes(profession.id);
            return (
              <label
                key={profession.id}
                className={`cursor-pointer rounded-full border px-3 py-1.5 text-sm font-semibold ${
                  selected
                    ? "border-brand-500 bg-brand-50 text-brand-700"
                    : "border-slate-200 bg-white text-slate-800"
                }`}
              >
                <input
                  type="checkbox"
                  name="professionIds"
                  value={profession.id}
                  checked={selected}
                  onChange={(event) =>
                    setSelectedProfessionIds((current) =>
                      event.target.checked
                        ? [...new Set([...current, profession.id])]
                        : current.filter((id) => id !== profession.id)
                    )
                  }
                  className="sr-only"
                />
                {profession.name}
              </label>
            );
          })}
        </div>
      </Field>
      <Field label="Subir imagen">
        <input name="imageFile" type="file" accept="image/*" className="rounded-md border border-slate-200 px-3 py-2" />
      </Field>
      <Field label="Imagen por URL opcional">
        <input name="imageUrl" className="rounded-md border border-slate-200 px-3 py-2" placeholder="https://..." />
      </Field>
      <button className="rounded-md bg-brand-500 px-4 py-3 font-semibold text-white" type="submit">
        Publicar trabajo
      </button>
    </form>
  );
}

function ProviderPostForm({ onSubmit }) {
  return (
    <form className="grid gap-4" onSubmit={onSubmit}>
      <Field label="Descripcion del trabajo realizado">
        <textarea name="description" rows={5} className="rounded-md border border-slate-200 px-3 py-2" required />
      </Field>
      <Field label="Subir imagen">
        <input name="imageFile" type="file" accept="image/*" className="rounded-md border border-slate-200 px-3 py-2" />
      </Field>
      <Field label="Imagen por URL opcional">
        <input name="imageUrl" className="rounded-md border border-slate-200 px-3 py-2" placeholder="https://..." />
      </Field>
      <button className="rounded-md bg-brand-500 px-4 py-3 font-semibold text-white" type="submit">
        Guardar publicacion
      </button>
    </form>
  );
}

function ProviderPostDetail({ post }) {
  const comments = post.comments || [];
  return (
    <div className="grid gap-4">
      {post.images?.[0]?.imageUrl && (
        <img src={post.images[0].imageUrl} alt="" className="max-h-96 w-full rounded-md bg-slate-50 object-contain" />
      )}
      <div className="rounded-md border border-slate-200 bg-white p-4">
        <p className="whitespace-pre-line text-slate-700">{post.description || "Trabajo realizado"}</p>
        <div className="mt-3 flex flex-wrap gap-2 text-sm font-semibold text-slate-600">
          <span className="rounded-full bg-slate-100 px-3 py-1">{post._count?.likes || 0} likes</span>
          <span className="rounded-full bg-slate-100 px-3 py-1">{post._count?.comments || 0} comentarios</span>
          {post.createdAt && <span className="rounded-full bg-slate-100 px-3 py-1">{formatDate(post.createdAt)}</span>}
        </div>
      </div>
      <section>
        <h3 className="mb-3 font-bold text-slate-950">Comentarios</h3>
        <div className="grid gap-2">
          {comments.map((comment) => (
            <article key={comment.id} className="rounded-md border border-slate-200 bg-white p-3">
              <div className="font-semibold text-slate-950">{comment.user?.name || "Usuario"}</div>
              <p className="mt-1 text-slate-700">{comment.content}</p>
              {comment.createdAt && <p className="mt-1 text-xs text-slate-400">{formatDate(comment.createdAt)}</p>}
            </article>
          ))}
          {comments.length === 0 && <EmptyState text="Todavia no hay comentarios en esta publicacion." />}
        </div>
      </section>
    </div>
  );
}

function JobDetail({ job, me, onApply, onContact }) {
  return (
    <div className="grid gap-4">
      {job.images?.[0]?.imageUrl && <img src={job.images[0].imageUrl} alt="" className="max-h-96 w-full rounded-md bg-slate-50 object-contain" />}
      <div className="flex flex-wrap gap-2">
        <span className="rounded-md bg-brand-50 px-2.5 py-1 font-semibold text-brand-700">{money(job.budget)}</span>
        <span className="rounded-md bg-slate-100 px-2.5 py-1 font-semibold text-slate-700">{job.district?.name || "Arequipa"}</span>
        <span className="rounded-md bg-slate-100 px-2.5 py-1 font-semibold text-slate-700">{urgencyLabel[job.urgency]}</span>
        {job.createdAt && <span className="rounded-md bg-slate-100 px-2.5 py-1 font-semibold text-slate-700">Publicado {formatDate(job.createdAt)}</span>}
      </div>
      <p className="whitespace-pre-line text-slate-700">{job.description}</p>
      {job.clientId !== me?.id && (
        <div className="flex gap-2">
          <button className="rounded-md bg-brand-500 px-4 py-2 font-semibold text-white" onClick={() => onApply(job.id)} type="button">
            Postular
          </button>
          <button className="rounded-md border border-slate-200 px-4 py-2 font-semibold" onClick={() => onContact(job.clientId)} type="button">
            Contactar cliente
          </button>
        </div>
      )}
    </div>
  );
}

function PublicProfile({ user, onContact, onOpenPost }) {
  return (
    <div className="grid gap-5">
      <div className="flex items-start gap-4">
        {avatar(user, "h-20 w-20")}
        <div>
          <div className="flex items-center gap-2">
            <h3 className="text-2xl font-bold">{user.name}</h3>
            {user.isPremium && <ShieldCheck className="text-brand-500" />}
          </div>
          <p className="text-slate-600">{user.mainProfession?.name || "Usuario"} Â· {user.district?.name || "Arequipa"}</p>
          <button className="mt-3 rounded-md bg-brand-500 px-4 py-2 font-semibold text-white" onClick={() => onContact(user.id)} type="button">
            Abrir chat
          </button>
        </div>
      </div>
      <p className="text-slate-700">{user.description || "Sin descripcion."}</p>
      <div className="grid gap-3 md:grid-cols-2">
        {(user.providerPosts || []).map((post) => (
          <button key={post.id} className="overflow-hidden rounded-md border border-slate-200 text-left" onClick={() => onOpenPost?.(post)} type="button">
            {post.images?.[0]?.imageUrl && <img src={post.images[0].imageUrl} alt="" className="h-44 w-full bg-slate-50 object-contain" />}
            <div className="p-4">
              <p className="line-clamp-3">{post.description}</p>
              <p className="mt-2 text-sm text-slate-500">
                {post._count?.likes || 0} likes · {post._count?.comments || 0} comentarios · {formatDate(post.createdAt)}
              </p>
            </div>
          </button>
        ))}
      </div>
    </div>
  );
}

function ProfileLoader({ api, userId, onClose, onContact, onOpenPost }) {
  const [user, setUser] = useState(null);
  const [error, setError] = useState("");

  useEffect(() => {
    api(`/users/${userId}`)
      .then(setUser)
      .catch((err) => setError(getApiError(err)));
  }, [api, userId]);

  return (
    <Modal title="Perfil" onClose={onClose}>
      {user && <PublicProfile user={user} onContact={onContact} onOpenPost={onOpenPost} />}
      {!user && !error && <EmptyState text="Cargando perfil..." />}
      {error && <EmptyState text={error} />}
    </Modal>
  );
}

function EmptyState({ text }) {
  return <div className="grid min-h-32 place-items-center rounded-md border border-dashed border-slate-200 bg-white p-6 text-center text-slate-500">{text}</div>;
}
