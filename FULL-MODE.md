# Full mode: all 19 Mantis skills, inside a container

Read this whole page before you try it. The safe install is enough for most people.

## What changes

The full set adds the skills that write exploit code and patches and then run them, to
prove a finding is real. Google's README says: "USE THIS ONLY IN ISOLATED, RESTRICTED
ENVIRONMENTS." That is the rule here too.

## The setup I recommend

1. Use Anthropic's official Claude Code devcontainer, from Anthropic's own repository:
   [github.com/anthropics/claude-code/tree/main/.devcontainer](https://github.com/anthropics/claude-code/tree/main/.devcontainer).
   It runs Claude Code in Docker with a firewall that blocks outgoing traffic except a
   short allowlist. I link to it instead of copying it: it is Anthropic's, and they keep
   it up to date.
2. Put a COPY of the project inside the container. Never mount your real folder, your
   home directory, your SSH keys or any cloud credentials.
3. Inside the container, download Mantis at a fixed commit and copy all of `skills/`
   into `~/.claude/skills/`. Do not install anything from it on your own machine.
4. Use an API key with a low spending limit, created only for this.

## What still is not safe, in plain words

- The container still has network. Claude Code needs it to talk to its API, and the
  allowlist in Anthropic's setup also includes GitHub and the Anthropic API. Code that
  runs in there could reach those.
- Your Claude login or API key lives inside the container while it runs. Code that runs
  in there could read it. That is why the key should be one you can delete afterwards.
- A container is a wall, not a guarantee. Google recommends an extra sandboxing layer
  with monitoring if you use the most capable models.
- Findings still have to be checked by a person who knows security before anyone acts
  on them or reports them.

If any of this is unclear, write to me before you run it, not after. I'll help you set it
up. Jacobo
