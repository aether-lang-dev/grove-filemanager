# new-file-explorer

A planning folder for an experiment: a team of Qwen4 agents builds an
MIT-licensed desktop file explorer in [Aether](https://github.com/aether-lang-dev/aether)
with [aether-ui](https://github.com/aether-lang-dev/aether-ui), in the
trailing-block builder style of Aether's
[closures-and-builder-dsl.md](https://github.com/aether-lang-dev/aether/blob/main/docs/closures-and-builder-dsl.md).

- [`PROMPT.md`](PROMPT.md): the one prompt for the team, the target.
- [`PLAN.md`](PLAN.md): the planning document: inputs, licence rules, which
  widget or module does each job, the DSLs, the order of work, testing, gaps.
- [`inputs/`](inputs/): six file managers that came before. Four MIT ones as
  submodules, two GPL ones as pictures and notes only. `inputs/INPUTS.md`
  says what each is good for; `inputs/fetch-pictures.sh` fetches the
  pictures, which are not kept in git.
- `ext/aether-ui`: the toolkit, as a submodule.

```sh
git submodule update --init
inputs/fetch-pictures.sh
```
