# Iterations

An iteration groups related changes that ship together. Each one has a tracking issue that lists
its stages and its approval model, a directory here with the plan and one file per stage, and an
integration branch.

## Layout

```text
iterations/
  README.md                  this file
  BACKLOG.md                 pending work not yet assigned to an iteration
  templates/
    iteration.md             template for an iteration README
    stage.md                 template for a stage record
  NNN-<slug>/
    README.md                goal, stages, approval model, closure
    NN-<stage-slug>.md       one record per stage
```

## Flow

1. Open the tracking issue with the stages, the approval model and the completion criteria.
2. Create `iteration/NNN-<slug>` from `main` and push it.
3. For each stage, branch from the iteration branch, change what the stage covers, fill in its
   record (scope, changes, validation, review) and open a pull request into the iteration branch.
   Merge it when its checks are green, as the approval model allows.
4. Close the iteration in its last stage: move pending items to [`BACKLOG.md`](BACKLOG.md) and fill
   in the closure section of the iteration README.
5. Open one pull request from the iteration branch into `main`. The maintainer confirms that merge,
   and any tag, as [`AGENTS.md`](../AGENTS.md) requires.

Stage records are evidence: write what was run and what it returned, not what should happen.
