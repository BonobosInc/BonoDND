import { ActorExtractor } from "./actor-extractor.mjs";
import { PROTOCOL } from "./protocol.mjs";

const MODULE_ID = "bonodnd-bridge";
const SOCKET_NAME = `module.${MODULE_ID}`;
const connectedUsers = new Map();

Hooks.once("init", () => {
  game.settings.register(MODULE_ID, "enabled", {
    name: game.i18n.localize(`${MODULE_ID}.settings.enabled.name`),
    hint: game.i18n.localize(`${MODULE_ID}.settings.enabled.hint`),
    scope: "world",
    config: true,
    type: Boolean,
    default: true,
  });

  game.settings.register(MODULE_ID, "shareNpcData", {
    name: game.i18n.localize(`${MODULE_ID}.settings.shareNpcData.name`),
    hint: game.i18n.localize(`${MODULE_ID}.settings.shareNpcData.hint`),
    scope: "world",
    config: true,
    type: Boolean,
    default: false,
  });
});

Hooks.once("ready", () => {
  if (!game.settings.get(MODULE_ID, "enabled")) return;
  if (!game.user.isGM) return;

  console.log(`${MODULE_ID} | GM bridge active, listening for BonoDND connections`);

  game.socket.on(SOCKET_NAME, (data, senderId) => {
    handleIncoming(data, senderId);
  });

  registerPushHooks();
});

async function handleIncoming(data, senderId) {
  if (!data?.type) return;
  if (!data.type.includes(".request")) return;

  const requestingUser = connectedUsers.get(senderId) ?? game.users.get(senderId) ?? null;
  console.log(`${MODULE_ID} | Received: ${data.type} from ${requestingUser?.name ?? senderId ?? 'unknown'}`);

  try {
    switch (data.type) {
      case PROTOCOL.HANDSHAKE_REQUEST:
        handleHandshake(data, senderId);
        break;
      case PROTOCOL.ACTOR_REQUEST:
        handleActorRequest(data);
        break;
      case PROTOCOL.ACTOR_HP_REQUEST:
        await handleActorHpRequest(data);
        break;
      case PROTOCOL.ACTORS_LIST_REQUEST:
        handleActorsListRequest(data, requestingUser);
        break;
      case PROTOCOL.ACTOR_FIELD_UPDATE_REQUEST:
        await handleActorFieldUpdateRequest(data, requestingUser);
        break;
      case PROTOCOL.ACTOR_REST_REQUEST:
        await handleActorRestRequest(data, requestingUser);
        break;
      default:
        sendError(data.requestId, "INVALID_REQUEST", `Unknown request type: ${data.type}`);
    }
  } catch (err) {
    console.error(`${MODULE_ID} | Error handling ${data.type}:`, err);
    sendError(data.requestId, "INTERNAL_ERROR", err.message);
  }
}

function emit(data) {
  game.socket.emit(SOCKET_NAME, data);
}

function sendError(requestId, code, message) {
  emit({ type: PROTOCOL.ERROR, requestId, code, message });
}

function handleHandshake(data, senderId) {
  if (data.userId) {
    const user = game.users.get(data.userId);
    if (user) {
      connectedUsers.set(senderId, user);
      console.log(`${MODULE_ID} | Mapped ${senderId} to user ${user.name}`);
    }
  }
  emit({
    type: PROTOCOL.HANDSHAKE_RESPONSE,
    requestId: data.requestId,
    moduleVersion: game.modules.get(MODULE_ID).version,
    foundryVersion: game.version,
    gameSystem: game.system.id,
    gmName: game.user.name,
    worldName: game.world.title,
    success: true,
  });
}

function handleActorRequest(data) {
  const actor = game.actors.get(data.actorId);
  if (!actor) {
    return sendError(data.requestId, "ACTOR_NOT_FOUND", "Actor not found");
  }
  emit({
    type: PROTOCOL.ACTOR_RESPONSE,
    requestId: data.requestId,
    actor: ActorExtractor.extract(actor, game.settings.get(MODULE_ID, "shareNpcData")),
  });
}

async function handleActorHpRequest(data) {
  const actor = game.actors.get(data.actorId);
  if (!actor) {
    return sendError(data.requestId, "ACTOR_NOT_FOUND", "Actor not found");
  }
  const updateData = {};
  if (data.hp !== undefined) updateData["system.attributes.hp.value"] = data.hp;
  if (data.tempHp !== undefined) updateData["system.attributes.hp.temp"] = data.tempHp;
  if (Object.keys(updateData).length === 0) {
    return sendError(data.requestId, "INVALID_REQUEST", "No HP fields provided");
  }
  await actor.update(updateData);
  emit({
    type: PROTOCOL.ACTOR_HP_RESPONSE,
    requestId: data.requestId,
    success: true,
  });
}

function handleActorsListRequest(data, requestingUser) {
  if (!requestingUser) {
    return emit({
      type: PROTOCOL.ACTORS_LIST_RESPONSE,
      requestId: data.requestId,
      actors: [],
    });
  }
  const ownedActors = game.actors
    .filter((a) => a.testUserPermission(requestingUser, "OWNER") && a.type === "character")
    .map((a) => ActorExtractor.extractSummary(a));
  emit({
    type: PROTOCOL.ACTORS_LIST_RESPONSE,
    requestId: data.requestId,
    actors: ownedActors,
  });
}

async function handleActorFieldUpdateRequest(data, requestingUser) {
  const actor = game.actors.get(data.actorId);
  if (!actor) {
    return sendError(data.requestId, "ACTOR_NOT_FOUND", "Actor not found");
  }
  if (!requestingUser || !actor.testUserPermission(requestingUser, "OWNER")) {
    return sendError(data.requestId, "PERMISSION_DENIED", "You do not own this actor");
  }
  if (!data.updates || Object.keys(data.updates).length === 0) {
    return sendError(data.requestId, "INVALID_REQUEST", "No update fields provided");
  }
  await actor.update(data.updates);
  emit({
    type: PROTOCOL.ACTOR_FIELD_UPDATE_RESPONSE,
    requestId: data.requestId,
    success: true,
  });
}

async function handleActorRestRequest(data, requestingUser) {
  const actor = game.actors.get(data.actorId);
  if (!actor) {
    return sendError(data.requestId, "ACTOR_NOT_FOUND", "Actor not found");
  }
  if (!requestingUser || !actor.testUserPermission(requestingUser, "OWNER")) {
    return sendError(data.requestId, "PERMISSION_DENIED", "You do not own this actor");
  }
  if (typeof actor.longRest !== "function") {
    return sendError(data.requestId, "UNSUPPORTED", "Actor does not support rest");
  }
  await actor.longRest({ dialog: false, chat: false });
  emit({
    type: PROTOCOL.ACTOR_REST_RESPONSE,
    requestId: data.requestId,
    success: true,
  });
}

function registerPushHooks() {
  Hooks.on("updateActor", (actor, changes) => {
    emit({
      type: PROTOCOL.ACTOR_UPDATE,
      actorId: actor.id,
      changes: flattenObject(changes),
    });
  });
}

function flattenObject(obj, prefix = "") {
  const result = {};
  for (const [key, value] of Object.entries(obj)) {
    const newKey = prefix ? `${prefix}.${key}` : key;
    if (value && typeof value === "object" && !Array.isArray(value)) {
      Object.assign(result, flattenObject(value, newKey));
    } else {
      result[newKey] = value;
    }
  }
  return result;
}
