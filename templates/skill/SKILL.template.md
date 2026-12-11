---
name: kuba-example-skill
description: One or two sentences saying what this skill does and when to use it, with the words a user would type (e.g. "Use when editing .cpp/.h/.cs files in ServeurVente or when a file shows broken accents").
# disable-model-invocation: true   # uncomment: only runs on an explicit /kuba-example-skill
# user-invocable: false            # uncomment: no slash command, AI only
---

# <Skill title>

## When to use

- <trigger 1>
- <trigger 2>

## Steps

1. Read [the reference guideline](../../guidelines/<folder>/<file>.md).
2. <action, with the exact command; scripts are relative to this skill folder>:

   ```powershell
   & "<this skill folder>\scripts\<Script>.ps1" -Param value
   ```

3. <check the result: what success looks like>

## Rules

- <non-negotiable rule specific to this skill>

## Pitfalls

- <known gotcha and its fix>
