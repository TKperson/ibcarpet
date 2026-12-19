# ibcarpet

A Carpet extension mod and a port of
[JoaCarpet](https://github.com/JoakimThorsen/JoaCarpet)'s insane behavior
feature to newer versions of Minecraft.

Insane behavior is used to test item entity RNG by giving the user control over
the random number generator to forcibly generate highly unlikely numbers
without waiting for hours.

Currently, this extension supports item entity RNG control for the following
actions:

- Breaking minecarts
- Pistons breaking blocks
- Breaking containers (chests, droppers, hoppers)
- Dispensing RNG (dispensers, crafters, droppers)
- Projectiles

## Usage

To start using IBCarpet (Insane Behaviors Carpet), run
`/carpet insaneBehaviors true`. Use `false` instead of `true` to turn everything
off.

By default, IBCarpet uses the trimodal distribution with an extremeness value of
0.5. The distributions provided by this mod can be configured using
`/carpet ibDistribution <distributionName>`. Distributions control how random
numbers are picked. Read the distribution descriptions below to understand when
to use each one.

## Distributions

- Minecraft default: [Triangle](#triangle-distribution)
- [Uniform](#uniform-distribution)
- [Bimodal](#bimodal-distribution)
- IBCarpet default: [Trimodal](#trimodal-distribution)
- [Discrete](#discrete-distribution)

### Triangle Distribution

This is the random number generator used by most of Minecraft's default item
entity position and velocity RNG. IBCarpet replaces these triangle-distribution
random numbers with custom ones that users can freely modify to fit their
needs. Some of the RNG replaced by IBCarpet comes from a uniform distribution
instead of a triangle distribution, but this does not affect the overall purpose
of IBCarpet.

Here's the current implementation of Minecraft's triangle distribution RNG:

```java
default double triangle(final double mean, final double spread) {
  return mean + spread * (this.nextDouble() - this.nextDouble());
}
```

`this.nextDouble()` generates a uniformly distributed number within `[0, 1)`.
`mean` and `spread` are usually constants, and they are not something we need to
worry about when learning how to use IBCarpet.

`this.nextDouble() - this.nextDouble()` is what gives the shape of the triangle
distribution. If we run this a bunch of times and collect the outputs into a
histogram where the Y-axis is the probability that numbers in that range on the
X-axis get picked, it will look like this:

![Triangle Distribution](https://raw.githubusercontent.com/TKperson/ibcarpet/main/assets/triangle_distribution.png)

The shape looks like a triangle where the peak is at 0 and the frequency
decreases as the RNG generates numbers closer to -1 and 1. This is exactly the
behavior we see in vanilla Minecraft. For example, a dropper dispenses items in
random directions, but from time to time, one or a few items travel further than
the rest. This is due to Minecraft's RNG picking numbers from a triangle
distribution; it mimics a normal distribution (bell curve), where values further
from the center are highly unlikely to happen, but will happen eventually given
enough time.

This is why insane behaviors are useful to many technical players. Instead of
testing or waiting for a really long time to catch highly unlikely events, this
Carpet extension allows players to catch those events much faster.

### Uniform Distribution

![Uniform Distribution](https://raw.githubusercontent.com/TKperson/ibcarpet/main/assets/uniform_distribution.png)

All numbers are equally likely to be picked within this distribution. This is
useful when testing a design over a long period of time. A uniform distribution
will most likely catch all edge cases when given enough time.

### Bimodal Distribution

![Bimodal Distribution](https://raw.githubusercontent.com/TKperson/ibcarpet/main/assets/bimodal_distribution.png)

This distribution is the complete opposite of the triangle distribution: all
the unlikely events from the triangle distribution are likely to happen in the
bimodal distribution. This is useful for testing only the very rare edge cases.

The extremeness of this distribution can be configured using
`/carpet ibBimodalExtremeness <value>`. `value` can be a number between `0` and
`1`, but it cannot be exactly `1`. `0` means a uniform distribution, and values
closer to `1` mean "very extreme edges." The default extremeness value is `0.5`.

### Trimodal Distribution

![Trimodal Distribution](https://raw.githubusercontent.com/TKperson/ibcarpet/main/assets/trimodal_distribution.png)

This distribution is similar to the bimodal distribution, but values around -1,
0, and 1 are more likely to happen instead of just values around -1 and 1. The
bimodal distribution is not great at covering axis-aligned extremes. For
example, when an item is dispensed from a dropper, it picks a random velocity
vector along the X and Z axes. Bimodal can only increase the probability of both
X and Z being extreme; it cannot increase only one axis at a time. This means
that, in this case, if bimodal has a high extremeness value, it is only useful
for testing items being dispensed diagonally, which can miss some edge cases
that happen when items travel parallel to the world axes.

The extremeness of this distribution can be configured using
`/carpet ibTrimodalExtremeness <value>`. `value` can be a number between 0 and
1, but it cannot be 1. `0` means a uniform distribution, and values closer to
`1` mean "very extreme edges and center." The default extremeness value is
`0.5`. Note that this value does not change the distribution as much as the
bimodal extremeness value changes its distribution.

### Discrete Distribution

![Discrete Distribution](https://raw.githubusercontent.com/TKperson/ibcarpet/main/assets/discrete_distribution.png)

Unlike the other distributions, the discrete distribution is not continuous. It
picks numbers randomly based on a pre-determined set of possible numbers. This
set of numbers can be configured using `/carpet ibDiscreteCuts <value>`. It's
better to show the pattern than to explain how discrete random numbers are
generated in IBCarpet.

Here's the pattern:

- Cut = 0, possible numbers are `[0, 1]`
- Cut = 1, possible numbers are `[0, 0.5, 1]`
- Cut = 2, possible numbers are `[0, 0.333..., 0.666..., 1]`
- Cut = 3, possible numbers are `[0, 0.25, 0.5, 0.75, 1]`

The possible numbers are like evenly slicing up a cake. The space between each
cut becomes thinner as the number of cuts increases. A value is picked from this
set of possible numbers as the generated number. As the number of cuts approaches
infinity, the distribution becomes uniform.

The discrete distribution is useful for testing most of the possible edge cases
very quickly. Since it has a limited number of possible values, it's very easy
to generate extreme values. Please remember that the discrete distribution can
help players quickly generate many important and unique extreme values, but it
does not cover all possibilities.

Unlike other distributions, this one has a range of `[-1, 1]` (inclusive)
instead of `(-1, 1)` (exclusive).

The default number of cuts is `4`. The discrete distribution supersedes the
systematic method of generating random numbers used in the original JoaCarpet
extension.

## Differences from JoaCarpet

JoaCarpet generates random numbers similarly to the discrete distribution.
However, the two main differences are that the discrete distribution is
independent (the previous generation does not affect the current generation)
and JoaCarpet is not memoryless (it has a counter that remembers how many times
random has been called). JoaCarpet's approach is to start with the most extreme
numbers: 0 and 1. When the counter reaches 1, it resets and automatically
increases the number of cuts so that the next iteration loops through 0, 0.5,
and 1. One major issue with this approach is that it requires manual user input
to reset the counter, and the counter is shared between all item entity
randomization events. If you have multiple droppers doing the same thing, some
of the droppers might never hit the edge cases. After leaving JoaCarpet's insane
behavior running for hours, you can encounter a dropper dispensing items at
basically the same location. This is because the "cuts" value gets way too big,
so the increment step between each item dispense is almost 0.

## Repository layout

- [`common/`](./common): source code and resources shared by every supported
  version, such as the distributions and common mixins.
- [`version/`](./version): version-specific sources, mixin configuration,
  `fabric.mod.json`, and `gradle.properties` for each supported Minecraft
  version.
- The root Gradle project combines `common/` with one selected version folder.

## Development

The default version is selected by `ibcarpet_version` in
[`gradle.properties`](./gradle.properties). To build a specific version without
building every version, pass `-Pibcarpet_version=<version>`:

```bash
./gradlew build -Pibcarpet_version=26.4.1
```

Available versions are the folders under `version/`: `1.21.11`, `26.1.2`,
`26.2`, `26.3`, `26.4`, and `26.4.1`. Each version reads its Fabric, Minecraft,
dependency, and mod properties from its own `version/<version>/gradle.properties`.

## Releasing

Use the release script with a version folder name. It updates that version's
`mod_version` to include the current date (`YY.MM.DD`), commits the change, and
creates a matching tag:

```bash
./script/release.sh 26.4.1
```

For example, on 2026-12-19 this sets
`mod_version=26.4.1-26.12.19` in `version/26.4.1/gradle.properties` and creates
the tag `26.4.1-26.12.19`. The script prints the command to push the release,
which looks like:

```bash
git push origin main 26.4.1-26.12.19
```

If that tag already exists locally or on the remote, the script deletes it and
recreates it at the current branch's HEAD. The remote defaults to `origin` and
can be overridden with `RELEASE_REMOTE=<remote>`.

You can still tag a commit with multiple version tags manually, for example:

```bash
git tag 26.4.1
git tag 26.4
git push origin main 26.4.1 26.4
```

The tag name selects the version folder to build. Tags such as `v26.4.1` and
date-suffixed tags such as `26.4.1-26.12.19` are also recognized. When publishing
to Modrinth, the changelog is generated from the commit messages between the
previous tag for that version and the pushed tag. If the version has no earlier
tag, the previous reachable tag is used as the starting point. The Modrinth
project description is also synced from this README on each tag release, with
image URLs converted to GitHub raw URLs so they render on Modrinth. The
`MODRINTH_TOKEN` secret must have both the `CREATE_VERSION` and `PROJECT_WRITE`
scopes. You can also run the `build-and-release` workflow manually from the
Actions tab to sync the description without publishing a release.
