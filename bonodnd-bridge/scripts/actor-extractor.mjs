function buildFullUrl(src) {
  if (!src) return null;
  if (src.startsWith("http://") || src.startsWith("https://") || src.startsWith("//")) {
    return src;
  }
  return `${window.location.origin}/${src}`;
}

export class ActorExtractor {
  static extractSummary(actor) {
    if (!actor) return null;
    return {
      id: actor.id,
      name: actor.name,
      type: actor.type,
      img: buildFullUrl(actor.img),
      level: actor.system?.details?.level ?? 0,
      class: this._getClassName(actor),
      race: actor.system?.details?.race?.name ?? actor.system?.details?.race ?? "",
      hp: {
        value: actor.system?.attributes?.hp?.value ?? 0,
        max: actor.system?.attributes?.hp?.max ?? 0,
      },
      ac: actor.system?.attributes?.ac?.value ?? 0,
    };
  }

  static extract(actor, includeNpcData = false) {
    if (!actor) return null;

    if (actor.type === "npc" && !includeNpcData) {
      return {
        id: actor.id,
        name: actor.name,
        type: actor.type,
        img: buildFullUrl(actor.img),
        system: {
          attributes: {
            hp: actor.system.attributes.hp,
            ac: { value: actor.system.attributes.ac.value },
          },
        },
        items: [],
      };
    }

    const raw = actor.system.toObject();
    const attrs = this._extractAttributes(actor);

    return {
      id: actor.id,
      name: actor.name,
      type: actor.type,
      img: buildFullUrl(actor.img),
      system: {
        ...raw,
        abilities: this._extractAbilities(actor),
        attributes: {
          ...raw.attributes,
          ac: attrs.ac,
          init: attrs.init,
          hp: { ...raw.attributes?.hp, ...attrs.hp },
          hd: attrs.hd,
          death: attrs.death,
          senses: attrs.senses,
          movement: attrs.movement,
          prof: attrs.prof,
          spellcasting: raw.attributes?.spellcasting ?? attrs.spellcasting,
          spelldc: attrs.spelldc,
          spellattack: attrs.spellattack,
        },
        details: { ...raw.details, ...this._extractDetails(actor) },
        skills: this._extractSkills(actor),
        traits: this._extractTraits(actor),
        currency: actor.system.currency ?? {},
        spells: this._extractSpellSlots(actor),
      },
      items: actor.items.map((i) => this._serializeItem(i)),
      effects: actor.effects.map((e) => e.toObject()),
      flags: foundry.utils.deepClone(actor.flags ?? {}),
    };
  }

  static _extractAbilities(actor) {
    const abilities = {};
    const keys = ["str", "dex", "con", "int", "wis", "cha"];
    for (const key of keys) {
      const ab = actor.system.abilities?.[key];
      if (ab) {
        abilities[key] = {
          value: ab.value,
          mod: ab.mod,
          save: typeof ab.save === "object" ? ab.save?.value ?? 0 : ab.save,
          proficient: ab.proficient,
        };
      }
    }
    return abilities;
  }

  static _extractAttributes(actor) {
    const attrs = actor.system.attributes;
    const spellcasting = attrs.spellcasting;
    const spellAbility = actor.system.abilities?.[spellcasting];
    const spellBonuses = actor.system.bonuses?.spell ?? {};
    const spellAttack = spellBonuses.attack ?? spellBonuses.attackBonus;
    const rawSpellDc = attrs.spelldc;
    const safeSpellDc =
      typeof rawSpellDc === "number" && Number.isFinite(rawSpellDc)
        ? rawSpellDc
        : null;
    return {
      hp: {
        value: attrs.hp?.value,
        max: attrs.hp?.max,
        temp: attrs.hp?.temp ?? 0,
      },
      ac: { value: attrs.ac?.value },
      init: { total: attrs.init?.total ?? 0 },
      movement: attrs.movement ?? {},
      spellcasting: spellcasting ?? null,
      prof: attrs.prof ?? 0,
      hd: {
        value: attrs.hd?.value ?? 0,
        max: attrs.hd?.max ?? 0,
        sizes: [...(attrs.hd?.sizes ?? [])],
      },
      death: {
        success: attrs.death?.success ?? 0,
        failure: attrs.death?.failure ?? 0,
      },
      exhaustion: attrs.exhaustion ?? 0,
      inspiration: attrs.inspiration ?? false,
      senses: attrs.senses ?? {},
      spelldc: safeSpellDc ??
        (spellAbility ? 8 + (attrs.prof ?? 0) + (spellAbility.mod ?? 0) : null),
      spellattack: spellAttack ??
        (spellAbility ? (attrs.prof ?? 0) + (spellAbility.mod ?? 0) : null),
    };
  }

  static _extractDetails(actor) {
    const details = actor.system.details ?? {};
    return {
      level: details.level ?? 0,
      race: details.race?.name ?? details.race ?? "",
      class: this._getClassName(actor),
      background: details.background?.name ?? details.background ?? "",
      xp: details.xp ?? { value: 0 },
      alignment: details.alignment ?? "",
      trait: details.trait ?? "",
      ideal: details.ideal ?? "",
      bond: details.bond ?? "",
      flaw: details.flaw ?? "",
      biography: details.biography ?? {},
      type: details.type ?? {},
      subclass: actor.items
        .filter((item) => item.type === "subclass")
        .map((item) => item.name)
        .join(" / "),
    };
  }

  static _getClassName(actor) {
    const classItems = actor.items.filter((i) => i.type === "class");
    if (classItems.length > 0) {
      return classItems.map((c) => `${c.name} ${c.system.levels}`).join(" / ");
    }
    return "";
  }

  static _extractSkills(actor) {
    const skills = {};
    for (const [key, skill] of Object.entries(actor.system.skills ?? {})) {
      skills[key] = {
        value: skill.value,
        total: skill.total,
        passive: skill.passive,
      };
    }
    return skills;
  }

  static _extractTraits(actor) {
    const traits = actor.system.traits ?? {};
    const type = actor.system.details?.type;
    return {
      languages: traits.languages ?? {},
      weaponProf: traits.weaponProf ?? {},
      armorProf: traits.armorProf ?? {},
      toolProf: traits.toolProf ?? {},
      size: traits.size ?? type?.value ?? type ?? "",
      di: traits.di ?? {},
      dr: traits.dr ?? {},
      dv: traits.dv ?? {},
      ci: traits.ci ?? {},
    };
  }

  static _extractSpellSlots(actor) {
    const spells = {};
    for (let i = 1; i <= 9; i++) {
      const slot = actor.system.spells?.[`spell${i}`];
      if (slot) {
        spells[`spell${i}`] = {
          value: slot.value,
          max: slot.max,
          override: slot.override,
        };
      }
    }

    const pact = actor.system.spells?.pact;
    const warlockClass = actor.items.find(
      (item) => item.type === "class" &&
        (item.system?.identifier === "warlock" || item.name?.toLowerCase() === "warlock"),
    );
    const warlockLevel = Number(warlockClass?.system?.levels ?? 0);
    const pactLevel = warlockLevel >= 9
      ? 5
      : warlockLevel >= 7
        ? 4
        : warlockLevel >= 5
          ? 3
          : warlockLevel >= 3
            ? 2
            : warlockLevel > 0
              ? 1
              : 0;
    if (pact && pactLevel > 0) {
      const key = `spell${pactLevel}`;
      spells[key] ??= { value: 0, max: 0, override: null };
      spells[key].value += pact.value ?? 0;
      spells[key].max += pact.max ?? 0;
    }

    return spells;
  }

  static _serializeItem(item) {
    const obj = item.toObject();
    obj.id = item.id;
    obj.img = buildFullUrl(item.img);
    obj.system = obj.system ?? {};
    if (item.type === "weapon") {
      obj.system.damages = item.labels?.damages ?? [];
      obj.system.attackBonus = item.labels?.toHit ?? item.system.attackBonus ?? "";
    }
    obj.effects = item.effects.map((e) => e.toObject());
    obj.labels = {
      damages: item.labels?.damages ?? [],
      toHit: item.labels?.toHit ?? null,
    };
    return obj;
  }
}
