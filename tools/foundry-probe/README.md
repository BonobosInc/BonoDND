# Foundry Actor Probe

This temporary developer tool connects to a Foundry world through the BonoDND
bridge, requests one actor, and reports which character-sheet fields are
present in the bridge payload.

Install dependencies from this directory:

```text
npm install
```

List users when you need to resolve a display name to an internal Foundry user ID:

```text
node probe.mjs --url vtt.bonodnd.de --list-users
```

Run it with a Foundry user ID and actor ID. The password is optional for a
passwordless development session:

```text
node probe.mjs --url vtt.bonodnd.de --user <foundry-user-id> --actor <actor-id> [--password <password>]
```

The script only prints the checklist and does not dump the complete actor
payload. It is intended for temporary developer use against the live
`vtt.bonodnd.de` instance. Avoid sharing terminal history or output because
the password is supplied as a command-line argument.
