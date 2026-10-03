#!/usr/bin/env node

import process from "node:process";
import { randomUUID } from "node:crypto";
import { io } from "socket.io-client";

const SOCKET_CHANNEL = "module.bonodnd-bridge";
const TYPES = {
  handshakeRequest: "bonodnd.handshake.request",
  actorRequest: "bonodnd.actor.request",
  error: "bonodnd.error",
};
const REQUEST_TIMEOUT_MS = 10_000;

const CHECKLIST = [
  {
    name: "Identity",
    fields: [
      ["id", "id"],
      ["name", "name"],
      ["type", "type"],
      ["portrait", "img"],
    ],
  },
  {
    name: "Abilities",
    fields: abilityFields(),
  },
  {
    name: "Core attributes",
    fields: [
      ["HP current", "system.attributes.hp.value"],
      ["HP maximum", "system.attributes.hp.max"],
      ["temporary HP", "system.attributes.hp.temp"],
      ["armor class", "system.attributes.ac.value"],
      ["initiative", "system.attributes.init.total"],
      ["movement", "system.attributes.movement"],
      ["spellcasting ability", "system.attributes.spellcasting"],
      ["proficiency bonus", "system.attributes.prof"],
      ["hit dice", "system.attributes.hd"],
      ["death save successes", "system.attributes.death.success"],
      ["death save failures", "system.attributes.death.failure"],
      ["exhaustion", "system.attributes.exhaustion"],
      ["inspiration", "system.attributes.inspiration"],
      ["senses", "system.attributes.senses"],
      ["spell save DC", "system.attributes.spelldc"],
      ["spell attack bonus", "system.attributes.spellattack"],
    ],
  },
  {
    name: "Character details",
    fields: [
      ["level", "system.details.level"],
      ["race", "system.details.race"],
      ["class", "system.details.class"],
      ["subclass", "system.details.subclass"],
      ["background", "system.details.background"],
      ["experience", "system.details.xp"],
      ["alignment", "system.details.alignment"],
      ["personality traits", "system.details.trait"],
      ["ideals", "system.details.ideal"],
      ["bonds", "system.details.bond"],
      ["flaws", "system.details.flaw"],
      ["biography", "system.details.biography"],
      ["size", "system.traits.size"],
      ["creature type", "system.details.type"],
    ],
  },
  {
    name: "Skills",
    fields: skillFields(),
  },
  {
    name: "Proficiencies and defenses",
    fields: [
      ["languages", "system.traits.languages"],
      ["weapon proficiencies", "system.traits.weaponProf"],
      ["armor proficiencies", "system.traits.armorProf"],
      ["tool proficiencies", "system.traits.toolProf"],
      ["damage immunities", "system.traits.di"],
      ["damage resistances", "system.traits.dr"],
      ["damage vulnerabilities", "system.traits.dv"],
      ["condition immunities", "system.traits.ci"],
    ],
  },
  {
    name: "Currency",
    fields: [
      ["platinum", "system.currency.pp"],
      ["gold", "system.currency.gp"],
      ["electrum", "system.currency.ep"],
      ["silver", "system.currency.sp"],
      ["copper", "system.currency.cp"],
    ],
  },
  {
    name: "Spell slots",
    fields: [
      ...Array.from({ length: 9 }, (_, index) => {
        const level = index + 1;
        return [
          [`level ${level} spell slots`, `system.spells.spell${level}`],
          [`level ${level} slot current`, `system.spells.spell${level}.value`],
          [`level ${level} slot maximum`, `system.spells.spell${level}.max`],
        ];
      }).flat(),
      ["cantrip slot data", "system.spells.spell0"],
      ["pact magic slots", "system.spells.pact"],
    ],
  },
  {
    name: "Items and actions",
    fields: [
      ["items array", "items"],
      ["weapon attack bonus (in a weapon item)", "items[].system.attackBonus"],
      ["weapon properties (in a weapon item)", "items[].system.properties"],
      ["weapon proficiency (in a weapon item)", "items[].system.proficient"],
      ["spell preparation mode (in a spell item)", "items[].system.preparation.mode"],
      ["spell prepared flag (in a spell item)", "items[].system.preparation.prepared"],
    ],
  },
];

function abilityFields() {
  return ["str", "dex", "con", "int", "wis", "cha"].flatMap((key) => [
    [`${key} score`, `system.abilities.${key}.value`],
    [`${key} modifier`, `system.abilities.${key}.mod`],
    [`${key} save`, `system.abilities.${key}.save`],
    [`${key} save proficiency`, `system.abilities.${key}.proficient`],
  ]);
}

function skillFields() {
  const keys = [
    "acr", "ani", "arc", "ath", "dec", "his", "ins", "itm", "inv",
    "med", "nat", "prc", "prf", "rel", "slt", "ste", "sur",
  ];
  return keys.flatMap((key) => [
    [`${key} value`, `system.skills.${key}.value`],
    [`${key} total`, `system.skills.${key}.total`],
    [`${key} passive`, `system.skills.${key}.passive`],
  ]);
}

function parseArgs(argv) {
  const args = {};
  for (let index = 0; index < argv.length; index += 1) {
    const value = argv[index];
    if (!value.startsWith("--")) continue;
    const key = value.slice(2);
    const next = argv[index + 1];
    if (!next || next.startsWith("--")) {
      args[key] = true;
    } else {
      args[key] = next;
      index += 1;
    }
  }
  return args;
}

function usage() {
  console.error(
    "Usage:\n" +
      "  node probe.mjs --url <url> --list-users\n" +
      "  node probe.mjs --url <url> --user <foundry-user-id> " +
      "--actor <actor-id> [--password <password>]",
  );
}

function normalizeUrl(value) {
  const url = value.startsWith("http") ? value : `https://${value}`;
  return url.replace(/\/$/, "");
}

async function getSession(url) {
  const response = await fetch(`${url}/join`);
  const cookie = response.headers.get("set-cookie")?.match(/(?:^|,\s*)session=([^;]+)/)?.[1];
  if (!cookie) {
    throw new Error(`GET /join did not return a session cookie (HTTP ${response.status})`);
  }

  const socketUrl = new URL(response.url).origin;
  return { cookie, socketUrl };
}

async function authenticate(url, cookie, user, password) {
  const response = await fetch(`${url}/join`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      cookie: `session=${cookie}`,
    },
    body: JSON.stringify({ action: "join", userid: user, password }),
  });
  const body = await response.text();
  if (!response.ok) {
    throw new Error(`POST /join failed (HTTP ${response.status}): ${body}`);
  }

  try {
    const result = JSON.parse(body);
    if (result.status && result.status !== "success") {
      throw new Error(`Foundry authentication failed: ${result.message ?? result.status}`);
    }
  } catch (error) {
    if (error instanceof SyntaxError) return;
    throw error;
  }
}

function connect(socketUrl, cookie) {
  return new Promise((resolve, reject) => {
    const socket = io(socketUrl, {
      transports: ["websocket", "polling"],
      query: { session: cookie },
      extraHeaders: {
        Cookie: `session=${cookie}`,
        Origin: socketUrl,
        Referer: `${socketUrl}/game`,
      },
      autoConnect: false,
    });
    const timer = setTimeout(() => {
      socket.disconnect();
      reject(new Error("Socket.IO connection timed out"));
    }, REQUEST_TIMEOUT_MS);
    socket.once("connect", () => {
      clearTimeout(timer);
      resolve(socket);
    });
    socket.once("connect_error", (error) => {
      clearTimeout(timer);
      socket.disconnect();
      reject(new Error(`Socket.IO connection failed: ${error.message}`));
    });
    socket.connect();
  });
}

function initializeWorld(socket) {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(
      () => reject(new Error("Timed out initializing Foundry world session")),
      REQUEST_TIMEOUT_MS,
    );
    socket.emit("world", (data) => {
      clearTimeout(timer);
      resolve(data);
    });
  });
}

async function listUsers(socket) {
  const joinData = await new Promise((resolve, reject) => {
    const timer = setTimeout(
      () => reject(new Error("Timed out waiting for Foundry user list")),
      REQUEST_TIMEOUT_MS,
    );
    socket.emit("getJoinData", (data) => {
      clearTimeout(timer);
      resolve(data);
    });
  });
  const users = joinData?.users ?? [];
  if (users.length === 0) {
    console.log("No Foundry users returned.");
    return;
  }
  for (const user of users) {
    console.log(`${user._id ?? "<no id>"}\t${user.name ?? "<unnamed>"}\trole=${user.role ?? "?"}`);
  }
}

function request(socket, type, data = {}) {
  return new Promise((resolve, reject) => {
    const requestId = randomUUID();
    const timer = setTimeout(() => {
      socket.off(SOCKET_CHANNEL, onMessage);
      reject(new Error(`Timed out waiting for ${type}`));
    }, REQUEST_TIMEOUT_MS);

    function onMessage(rawData) {
      const message = Array.isArray(rawData) ? rawData[0] : rawData;
      if (!message || message.requestId !== requestId) return;
      clearTimeout(timer);
      socket.off(SOCKET_CHANNEL, onMessage);
      if (message.type === TYPES.error) {
        reject(new Error(`${message.code ?? "ERROR"}: ${message.message ?? "Unknown error"}`));
      } else {
        resolve(message);
      }
    }

    socket.on(SOCKET_CHANNEL, onMessage);
    socket.emit(SOCKET_CHANNEL, { type, requestId, ...data });
  });
}

function getPath(value, path) {
  if (path === "items") return value?.items;
  if (path.startsWith("items[].")) {
    const itemPath = path.slice("items[].".length).split(".");
    return (value?.items ?? [])
      .map((item) => getPath(item, itemPath.join(".")))
      .filter((item) => item !== undefined && item !== null);
  }
  return path.split(".").reduce((current, key) => current?.[key], value);
}

function isPresent(value) {
  if (value === undefined || value === null) return false;
  if (typeof value === "string") return value.trim().length > 0;
  if (Array.isArray(value)) return value.length > 0;
  return true;
}

function formatValue(value) {
  if (Array.isArray(value)) return `${value.length} matching item(s)`;
  if (typeof value === "object") return JSON.stringify(value);
  return String(value);
}

function printReport(actor) {
  let present = 0;
  let missing = 0;
  console.log(`\nActor: ${actor.name ?? "<unnamed>"} (${actor.id ?? "<no id>"})`);
  console.log("Bridge payload checklist");

  for (const group of CHECKLIST) {
    console.log(`\n== ${group.name} ==`);
    for (const [label, path] of group.fields) {
      const value = getPath(actor, path);
      if (isPresent(value)) {
        present += 1;
        console.log(`  ✓ ${label}: ${path} = ${formatValue(value)}`);
      } else {
        missing += 1;
        console.log(`  ✗ ${label}: ${path} (MISSING)`);
      }
    }
  }

  console.log(`\nSummary: ${present} present / ${missing} missing`);
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!args.url || (!args["list-users"] && (!args.user || !args.actor))) {
    usage();
    process.exitCode = 2;
    return;
  }

  const url = normalizeUrl(args.url);
  let socket;
  try {
    const { cookie, socketUrl } = await getSession(url);

    if (args["list-users"]) {
      socket = await connect(socketUrl, cookie);
      await listUsers(socket);
      return;
    }

    await authenticate(url, cookie, args.user, args.password ?? "");
    socket = await connect(socketUrl, cookie);

    await initializeWorld(socket);

    const handshake = await request(socket, TYPES.handshakeRequest, { userId: args.user });
    console.log(
      `Connected to ${handshake.worldName ?? "Foundry"} ` +
        `(bridge ${handshake.moduleVersion ?? "unknown"}, Foundry ${handshake.foundryVersion ?? "unknown"})`,
    );

    const actorId = args.actor.replace(/^Actor\./, "");
    const response = await request(socket, TYPES.actorRequest, { actorId });
    if (!response.actor) throw new Error("Bridge returned no actor payload");
    printReport(response.actor);
  } catch (error) {
    console.error(`Probe failed: ${error.message}`);
    process.exitCode = 1;
  } finally {
    socket?.disconnect();
  }
}

await main();
