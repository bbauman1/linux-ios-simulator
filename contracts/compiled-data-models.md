# Compiled Core Data models

Written by `xcode-build`, to be read by `NSManagedObjectModel`.

- `Shop.xcdatamodeld` becomes `Shop.momd`: one `.mom` file per version, and `VersionInfo.plist`, whose
  `NSManagedObjectModel_CurrentVersionName` is the name of the version to load. A lone `Shop.xcdatamodel` becomes `Shop.mom`.
- Each `.mom` is a JSON file. It is not Apple's format.

The top level has `version` (1), `versionIdentifiers`, `entities`, and if there are any, `configurations` (`name` and names of
`entities`) and `fetchRequests`. Keys that are absent are false, empty or not set. Ignore keys that you do not know.

| In | Key | Meaning |
| --- | --- | --- |
| Everything | `name`, `renamingIdentifier`, `versionHashModifier`, `userInfo` | |
| Entity | `class`, `module` | The Swift class is `module.class`. Generated classes have the Objective-C name `class`, so try both |
| | `parent`, `abstract`, `spotlightDisplayName` | Properties of the parent are not repeated |
| | `attributes`, `relationships`, `fetchedProperties`, `indexes` | |
| | `uniquenessConstraints` | Lists of property names |
| Any property | `optional`, `transient`, `indexedBySpotlight` | |
| Attribute | `type` | Xcode's name: `Integer 16`, `Integer 32`, `Integer 64`, `Decimal`, `Double`, `Float`, `String`, `Boolean`, `Date`, `Binary`, `UUID`, `URI`, `Transformable`, `Composite`, `Undefined` |
| | `default`, `minimum`, `maximum` | Numbers and booleans are themselves, dates are seconds since 2001, everything else is text. Limits of a string are lengths |
| | `class`, `valueTransformer` | For `Transformable`. `class` can be a Swift type such as `[String]` |
| | `regularExpression`, `externalStorage`, `derivation`, `preservedAfterDeletion`, `cloudEncryption` | |
| Relationship | `destination`, `inverse` | An entity, and the name of its relationship, which one of its parents may declare |
| | `toMany`, `ordered`, `minimumCount`, `maximumCount` | |
| | `deleteRule` | `nullify`, `cascade`, `deny` or `noAction` |
| Fetched property | `fetchRequest` | |
| Fetch request | `entity`, `predicate`, `limit`, `batchSize`, `resultType` and the options that Xcode saves | `predicate` is a format string |
| Index | `elements` | Each has a `property` or an `expression`, a `type` (`binary` or `rtree`) and `ascending`. Older indexes have no `name` |

## Mapping models

`Move.xcmappingmodel` becomes `Move.cdm`, a JSON file that `NSMappingModel` reads. `source` and `destination` are the names of the
versions it leads from and to, such as `Shop 2`: an app looks for a mapping model with the names of its two `.mom` files. `entities`
are in the order in which they run.

| In | Key | Meaning |
| --- | --- | --- |
| Entity mapping | `source`, `destination`, `name` | Names of entities. Without a `name` it is `<source>To<destination>` |
| | `policy` | The class of the migration policy, with its module |
| | `attributes`, `relationships` | |
| Property mapping | `name`, `expression` | A format string, such as `$source.isPublic`. Without one the value comes from the property of the same name |
