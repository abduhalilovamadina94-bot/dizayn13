const http = require("http");
const fs = require("fs");
const path = require("path");
const crypto = require("crypto");

const PORT = Number(process.env.PORT || 5177);
const ROOT = __dirname;
const PUBLIC = path.join(ROOT, "public");
const DATA_DIR = path.join(ROOT, "data");
const DB_FILE = path.join(DATA_DIR, "db.json");
const UPLOAD_DIR = path.join(PUBLIC, "uploads");
const TOKEN_COOKIE = "dignets_session";

for (const dir of [DATA_DIR, UPLOAD_DIR]) fs.mkdirSync(dir, { recursive: true });

function hash(value) {
  return crypto.createHash("sha256").update(String(value)).digest("hex");
}

function uid(prefix) {
  return `${prefix}_${crypto.randomUUID()}`;
}

function nowMinus(minutes) {
  return Date.now() - minutes * 60 * 1000;
}

function seedDb() {
  return {
    users: [
      makeUser("u_madina", "Madina Karimova", "madina", "madina@dignets.local", "Founder. DigNets beta user.", ["u_aziz", "u_samira"], ["u_aziz", "u_samira", "u_temur"]),
      makeUser("u_aziz", "Aziz Rahmon", "aziz", "aziz@dignets.local", "Full-stack builder and product lead.", ["u_madina"], ["u_madina", "u_samira"]),
      makeUser("u_samira", "Samira N.", "samira", "samira@dignets.local", "Video stories, culture and startup notes.", ["u_madina", "u_aziz"], ["u_madina"]),
      makeUser("u_temur", "Temur Dev", "temur", "temur@dignets.local", "AI, APIs and community tools.", ["u_madina"], ["u_madina"])
    ],
    posts: [
      makePost("p_1", "u_madina", "DigNets yangi dizayn: chat, reels, story va community bitta joyda. #startup #dignets", "spotlight", ["startup", "dignets"], nowMinus(32)),
      makePost("p_2", "u_samira", "Story va live efir uchun media-first UI. Telefon ekranida ham tez ishlaydi. #creator", "reel", ["creator"], nowMinus(83)),
      makePost("p_3", "u_temur", "API + realtime server tayyor bo'lsa, app internet orqali ham ishlaydi. #api #realtime", "code", ["api", "realtime"], nowMinus(120))
    ],
    chats: [
      {
        id: "chat_main",
        type: "direct",
        title: "",
        members: ["u_madina", "u_aziz"],
        pinned: false,
        messages: [
          makeMessage("u_aziz", "Salom, DigNets public serverga tayyormi?", nowMinus(22)),
          makeMessage("u_madina", "Ha, API va realtime qatlam tayyorlanmoqda.", nowMinus(20))
        ],
        updatedAt: nowMinus(20)
      },
      {
        id: "group_startup",
        type: "group",
        title: "Startup House",
        members: ["u_madina", "u_aziz", "u_samira", "u_temur"],
        pinned: true,
        messages: [
          makeMessage("u_temur", "Bugun QR login va notification flow ko'ramiz.", nowMinus(54)),
          makeMessage("u_samira", "Story dizayni ham tayyor.", nowMinus(49))
        ],
        updatedAt: nowMinus(49)
      }
    ],
    communities: [
      { id: "com_1", name: "Startup House", handle: "startup-house", about: "Founders, designers and developers for DigNets beta.", members: ["u_madina", "u_aziz", "u_samira", "u_temur"], color: "#19c37d", createdAt: nowMinus(900) },
      { id: "com_2", name: "AI Creators", handle: "ai-creators", about: "AI bilan yangi kontent, bot va product idealar.", members: ["u_madina", "u_temur"], color: "#a855f7", createdAt: nowMinus(700) }
    ],
    notifications: [
      { id: "n_1", userId: "u_madina", title: "New message", text: "Aziz sizga xabar yubordi.", read: false, createdAt: nowMinus(18) },
      { id: "n_2", userId: "u_madina", title: "Community", text: "Startup House guruhida yangi aktivlik bor.", read: false, createdAt: nowMinus(45) }
    ],
    calls: [
      { id: "call_1", title: "Team sync", type: "voice", members: ["u_madina", "u_aziz", "u_temur"], active: true, createdAt: nowMinus(12) },
      { id: "call_2", title: "Design review", type: "video", members: ["u_madina", "u_samira"], active: false, createdAt: nowMinus(240) }
    ],
    sessions: {}
  };
}

function makeUser(id, name, username, email, bio, followers = [], following = []) {
  return {
    id,
    name,
    username,
    email,
    phone: "",
    passwordHash: hash("demo12345"),
    avatar: "",
    bio,
    location: "Tashkent, Uzbekistan",
    followers,
    following,
    blocked: [],
    settings: { theme: "dark", notifications: true, readReceipts: true, compactMode: false },
    createdAt: nowMinus(1500)
  };
}

function makePost(id, userId, caption, mediaType, hashtags, createdAt) {
  return {
    id,
    userId,
    caption,
    mediaUrl: "",
    mediaType,
    hashtags,
    likes: [],
    saves: [],
    comments: [],
    createdAt
  };
}

function makeMessage(userId, text, createdAt = Date.now()) {
  return { id: uid("m"), userId, text, attachments: [], reactions: {}, status: "sent", createdAt };
}

function readDb() {
  if (!fs.existsSync(DB_FILE)) fs.writeFileSync(DB_FILE, JSON.stringify(seedDb(), null, 2));
  const db = JSON.parse(fs.readFileSync(DB_FILE, "utf8"));
  const seeded = seedDb();
  for (const key of ["users", "posts", "chats", "communities", "notifications", "calls"]) {
    if (!Array.isArray(db[key])) db[key] = seeded[key];
  }
  if (!db.sessions || typeof db.sessions !== "object") db.sessions = {};
  for (const user of db.users) {
    user.followers ||= [];
    user.following ||= [];
    user.blocked ||= [];
    user.settings ||= { theme: "dark", notifications: true, readReceipts: true, compactMode: false };
    user.location ||= "Tashkent, Uzbekistan";
  }
  writeDb(db);
  return db;
}

function writeDb(nextDb) {
  fs.writeFileSync(DB_FILE, JSON.stringify(nextDb, null, 2));
}

let db = readDb();
const clients = new Set();

function publicUser(user) {
  if (!user) return null;
  const { passwordHash, email, ...safe } = user;
  return safe;
}

function parseCookies(req) {
  return Object.fromEntries((req.headers.cookie || "").split(";").filter(Boolean).map((part) => {
    const index = part.indexOf("=");
    return [part.slice(0, index).trim(), decodeURIComponent(part.slice(index + 1))];
  }));
}

function currentUser(req) {
  const token = parseCookies(req)[TOKEN_COOKIE];
  const userId = db.sessions[token];
  return publicUser(db.users.find((user) => user.id === userId));
}

function privateUser(id) {
  return db.users.find((user) => user.id === id);
}

function send(res, status, payload, headers = {}) {
  res.writeHead(status, { "Content-Type": "application/json; charset=utf-8", ...headers });
  res.end(JSON.stringify(payload));
}

function parseBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    req.on("data", (chunk) => chunks.push(chunk));
    req.on("end", () => {
      const buffer = Buffer.concat(chunks);
      const type = req.headers["content-type"] || "";
      try {
        if (type.includes("application/json")) return resolve(JSON.parse(buffer.toString() || "{}"));
        if (type.includes("multipart/form-data")) return resolve(parseMultipart(buffer, type));
        resolve({});
      } catch (error) {
        reject(error);
      }
    });
  });
}

function parseMultipart(buffer, contentType) {
  const boundaryMatch = contentType.match(/boundary=(.+)$/);
  if (!boundaryMatch) return {};
  const boundary = Buffer.from("--" + boundaryMatch[1]);
  const result = {};
  let start = buffer.indexOf(boundary) + boundary.length + 2;
  while (start > boundary.length) {
    const next = buffer.indexOf(boundary, start);
    if (next < 0) break;
    const part = buffer.slice(start, next - 2);
    const split = part.indexOf(Buffer.from("\r\n\r\n"));
    if (split > -1) {
      const header = part.slice(0, split).toString();
      const body = part.slice(split + 4);
      const name = (header.match(/name="([^"]+)"/) || [])[1];
      const filename = (header.match(/filename="([^"]*)"/) || [])[1];
      const mime = (header.match(/Content-Type: ([^\r\n]+)/) || [])[1] || "application/octet-stream";
      if (name && filename) result[name] = { filename, mime, buffer: body };
      else if (name) result[name] = body.toString();
    }
    start = next + boundary.length + 2;
  }
  return result;
}

function broadcast(type, payload, targetUserIds = []) {
  const data = `event: ${type}\ndata: ${JSON.stringify(payload)}\n\n`;
  for (const client of clients) {
    if (!targetUserIds.length || targetUserIds.includes(client.userId)) client.res.write(data);
  }
}

function hydratePost(post) {
  return {
    ...post,
    user: publicUser(privateUser(post.userId)),
    comments: (post.comments || []).map((comment) => ({ ...comment, user: publicUser(privateUser(comment.userId)) }))
  };
}

function rankPosts(posts, viewer, query = "") {
  const q = query.toLowerCase().replace("#", "");
  const following = new Set(viewer?.following || []);
  return posts.map((post) => {
    const ageHours = Math.max(1, (Date.now() - post.createdAt) / 3600000);
    const freshness = 110 / ageHours;
    const engagement = (post.likes?.length || 0) * 4 + (post.comments?.length || 0) * 7 + (post.saves?.length || 0) * 6;
    const relationship = following.has(post.userId) ? 22 : 0;
    const mediaQuality = ["image", "video", "reel", "spotlight"].includes(post.mediaType) ? 18 : 8;
    const hashtagMatch = q && ((post.caption || "").toLowerCase().includes(q) || (post.hashtags || []).some((tag) => tag.includes(q))) ? 40 : 0;
    return { ...post, score: Math.round(freshness + engagement + relationship + mediaQuality + hashtagMatch) };
  }).sort((a, b) => b.score - a.score);
}

function hydrateChat(chat) {
  const last = chat.messages[chat.messages.length - 1];
  return {
    ...chat,
    members: chat.members.map((id) => publicUser(privateUser(id))).filter(Boolean),
    lastMessage: last || null,
    score: (chat.pinned ? 10000000000000 : 0) + chat.updatedAt
  };
}

function saveUpload(file) {
  if (!file || !file.buffer || !file.buffer.length) return { mediaUrl: "", mediaType: "spotlight" };
  const ext = path.extname(file.filename).toLowerCase() || (file.mime.startsWith("video") ? ".mp4" : ".jpg");
  const filename = `${Date.now()}-${crypto.randomUUID()}${ext}`;
  fs.writeFileSync(path.join(UPLOAD_DIR, filename), file.buffer);
  return { mediaUrl: `/uploads/${filename}`, mediaType: file.mime.startsWith("video") ? "video" : "image" };
}

function staticFile(req, res) {
  const route = decodeURIComponent(req.url.split("?")[0]);
  const safePath = route === "/" ? "/index.html" : route;
  const file = path.normalize(path.join(PUBLIC, safePath));
  if (!file.startsWith(PUBLIC) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
    if (!route.startsWith("/api/")) return staticFile({ ...req, url: "/" }, res);
    res.writeHead(404);
    res.end("Not found");
    return;
  }
  const ext = path.extname(file).toLowerCase();
  const types = {
    ".html": "text/html",
    ".css": "text/css",
    ".js": "text/javascript",
    ".json": "application/json",
    ".svg": "image/svg+xml",
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".gif": "image/gif",
    ".mp4": "video/mp4",
    ".webm": "video/webm"
  };
  res.writeHead(200, { "Content-Type": `${types[ext] || "application/octet-stream"}; charset=utf-8` });
  fs.createReadStream(file).pipe(res);
}

const server = http.createServer(async (req, res) => {
  try {
    const url = new URL(req.url, `http://${req.headers.host}`);

    if (url.pathname === "/api/events") {
      const viewer = currentUser(req);
      res.writeHead(200, { "Content-Type": "text/event-stream", "Cache-Control": "no-cache", Connection: "keep-alive" });
      const client = { res, userId: viewer?.id || "" };
      clients.add(client);
      res.write(`event: ready\ndata: {}\n\n`);
      req.on("close", () => clients.delete(client));
      return;
    }

    if (url.pathname === "/api/health") return send(res, 200, { ok: true, service: "DigNets", time: Date.now() });
    if (url.pathname === "/api/me") return send(res, 200, { user: currentUser(req) });

    if (url.pathname === "/api/signup" && req.method === "POST") {
      const body = await parseBody(req);
      const username = String(body.username || "").toLowerCase().replace(/[^a-z0-9_]/g, "");
      if (username.length < 3) return send(res, 400, { error: "Username kamida 3 belgi bo'lishi kerak." });
      if (db.users.some((user) => user.username === username)) return send(res, 409, { error: "Bu username band." });
      if (String(body.password || "").length < 6) return send(res, 400, { error: "Parol kamida 6 belgi bo'lishi kerak." });
      const user = {
        id: uid("u"),
        name: String(body.name || "DigNets User").slice(0, 60),
        username,
        email: String(body.email || "").toLowerCase(),
        phone: String(body.phone || ""),
        passwordHash: hash(body.password),
        avatar: "",
        bio: "New DigNets member.",
        location: "Tashkent, Uzbekistan",
        followers: [],
        following: [],
        blocked: [],
        settings: { theme: "dark", notifications: true, readReceipts: true, compactMode: false },
        createdAt: Date.now()
      };
      db.users.push(user);
      const token = crypto.randomUUID();
      db.sessions[token] = user.id;
      writeDb(db);
      return send(res, 201, { user: publicUser(user) }, { "Set-Cookie": `${TOKEN_COOKIE}=${token}; Path=/; HttpOnly; SameSite=Lax` });
    }

    if (url.pathname === "/api/login" && req.method === "POST") {
      const body = await parseBody(req);
      const handle = String(body.handle || "").toLowerCase().replace("@", "");
      const user = db.users.find((item) => item.username === handle || item.email === handle || item.phone === handle);
      if (!user || user.passwordHash !== hash(body.password || "")) return send(res, 401, { error: "Login yoki parol noto'g'ri." });
      const token = crypto.randomUUID();
      db.sessions[token] = user.id;
      writeDb(db);
      return send(res, 200, { user: publicUser(user) }, { "Set-Cookie": `${TOKEN_COOKIE}=${token}; Path=/; HttpOnly; SameSite=Lax` });
    }

    if (url.pathname === "/api/logout" && req.method === "POST") return send(res, 200, { ok: true }, { "Set-Cookie": `${TOKEN_COOKIE}=; Path=/; Max-Age=0` });

    const viewer = currentUser(req);
    if (!viewer && url.pathname.startsWith("/api/")) return send(res, 401, { error: "Avval kiring." });

    if (url.pathname === "/api/bootstrap") {
      const ranked = rankPosts(db.posts, viewer, url.searchParams.get("q") || "").map(hydratePost);
      const chats = db.chats.filter((chat) => chat.members.includes(viewer.id)).map(hydrateChat).sort((a, b) => b.score - a.score);
      return send(res, 200, {
        user: viewer,
        users: db.users.map(publicUser),
        posts: ranked,
        chats,
        communities: db.communities,
        notifications: db.notifications.filter((item) => item.userId === viewer.id).sort((a, b) => b.createdAt - a.createdAt),
        calls: db.calls
      });
    }

    if (url.pathname === "/api/search") {
      const q = (url.searchParams.get("q") || "").toLowerCase();
      return send(res, 200, {
        users: db.users.filter((user) => user.username.includes(q) || user.name.toLowerCase().includes(q)).map(publicUser),
        posts: rankPosts(db.posts, viewer, q).map(hydratePost),
        communities: db.communities.filter((com) => com.name.toLowerCase().includes(q) || com.handle.includes(q))
      });
    }

    if (url.pathname === "/api/post" && req.method === "POST") {
      const body = await parseBody(req);
      const media = saveUpload(body.media);
      const caption = String(body.caption || "").slice(0, 700);
      const hashtags = [...caption.matchAll(/#([a-z0-9_]+)/gi)].map((match) => match[1].toLowerCase());
      const post = { id: uid("p"), userId: viewer.id, caption, ...media, hashtags, likes: [], saves: [], comments: [], createdAt: Date.now() };
      db.posts.push(post);
      writeDb(db);
      const hydrated = hydratePost(post);
      broadcast("feed", hydrated);
      return send(res, 201, { post: hydrated });
    }

    if (url.pathname.startsWith("/api/post/") && req.method === "POST") {
      const [, , , postId, action] = url.pathname.split("/");
      const post = db.posts.find((item) => item.id === postId);
      if (!post) return send(res, 404, { error: "Post topilmadi." });
      const body = await parseBody(req);
      if (action === "like") post.likes = post.likes.includes(viewer.id) ? post.likes.filter((id) => id !== viewer.id) : [...post.likes, viewer.id];
      if (action === "save") post.saves = post.saves.includes(viewer.id) ? post.saves.filter((id) => id !== viewer.id) : [...post.saves, viewer.id];
      if (action === "comment") post.comments.push({ id: uid("c"), userId: viewer.id, text: String(body.text || "").slice(0, 240), createdAt: Date.now() });
      writeDb(db);
      const hydrated = hydratePost(post);
      broadcast("feed:update", hydrated);
      return send(res, 200, { post: hydrated });
    }

    if (url.pathname === "/api/chats") {
      const chats = db.chats.filter((chat) => chat.members.includes(viewer.id)).map(hydrateChat).sort((a, b) => b.score - a.score);
      return send(res, 200, { chats });
    }

    if (url.pathname === "/api/message" && req.method === "POST") {
      const body = await parseBody(req);
      const text = String(body.text || "").trim().slice(0, 1500);
      if (!text) return send(res, 400, { error: "Xabar bo'sh bo'lmasin." });
      let chat = db.chats.find((item) => item.id === body.chatId);
      if (!chat && body.to) chat = db.chats.find((item) => item.type === "direct" && item.members.includes(viewer.id) && item.members.includes(body.to));
      if (!chat && body.to) {
        chat = { id: uid("chat"), type: "direct", title: "", members: [viewer.id, body.to], pinned: false, messages: [], updatedAt: Date.now() };
        db.chats.push(chat);
      }
      if (!chat || !chat.members.includes(viewer.id)) return send(res, 404, { error: "Chat topilmadi." });
      const message = makeMessage(viewer.id, text);
      chat.messages.push(message);
      chat.updatedAt = message.createdAt;
      for (const member of chat.members.filter((id) => id !== viewer.id)) {
        db.notifications.push({ id: uid("n"), userId: member, title: "New message", text: `${viewer.name}: ${text.slice(0, 80)}`, read: false, createdAt: Date.now() });
      }
      writeDb(db);
      const hydrated = hydrateChat(chat);
      broadcast("message", { chat: hydrated, message }, chat.members);
      return send(res, 201, { chat: hydrated, message });
    }

    if (url.pathname === "/api/chat" && req.method === "POST") {
      const body = await parseBody(req);
      const members = [...new Set([viewer.id, ...(body.members || [])])].filter((id) => db.users.some((user) => user.id === id));
      if (members.length < 2) return send(res, 400, { error: "Kamida 2 ta member kerak." });
      const chat = { id: uid("chat"), type: body.type || "group", title: String(body.title || "New group").slice(0, 80), members, pinned: false, messages: [], updatedAt: Date.now() };
      db.chats.push(chat);
      writeDb(db);
      const hydrated = hydrateChat(chat);
      broadcast("chat", hydrated, members);
      return send(res, 201, { chat: hydrated });
    }

    if (url.pathname === "/api/community" && req.method === "POST") {
      const body = await parseBody(req);
      const community = { id: uid("com"), name: String(body.name || "New Community").slice(0, 80), handle: String(body.handle || uid("group")).toLowerCase().replace(/[^a-z0-9-]/g, ""), about: String(body.about || "").slice(0, 240), members: [viewer.id], color: body.color || "#19c37d", createdAt: Date.now() };
      db.communities.push(community);
      writeDb(db);
      broadcast("community", community);
      return send(res, 201, { community });
    }

    if (url.pathname === "/api/profile" && req.method === "POST") {
      const body = await parseBody(req);
      const user = privateUser(viewer.id);
      user.name = String(body.name || user.name).slice(0, 60);
      user.bio = String(body.bio || user.bio).slice(0, 180);
      user.location = String(body.location || user.location).slice(0, 90);
      user.phone = String(body.phone || user.phone).slice(0, 30);
      writeDb(db);
      return send(res, 200, { user: publicUser(user) });
    }

    if (url.pathname === "/api/settings" && req.method === "POST") {
      const body = await parseBody(req);
      const user = privateUser(viewer.id);
      user.settings = { ...user.settings, ...body };
      writeDb(db);
      return send(res, 200, { user: publicUser(user) });
    }

    if (url.pathname === "/api/notifications/read" && req.method === "POST") {
      for (const item of db.notifications.filter((n) => n.userId === viewer.id)) item.read = true;
      writeDb(db);
      return send(res, 200, { ok: true });
    }

    if (url.pathname === "/api/call" && req.method === "POST") {
      const body = await parseBody(req);
      const call = { id: uid("call"), title: String(body.title || "DigNets call").slice(0, 80), type: body.type || "voice", members: [...new Set([viewer.id, ...(body.members || [])])], active: true, createdAt: Date.now() };
      db.calls.unshift(call);
      writeDb(db);
      broadcast("call", call, call.members);
      return send(res, 201, { call });
    }

    staticFile(req, res);
  } catch (error) {
    send(res, 500, { error: error.message });
  }
});

server.listen(PORT, "0.0.0.0", () => {
  console.log(`DigNets running on http://localhost:${PORT}`);
});
