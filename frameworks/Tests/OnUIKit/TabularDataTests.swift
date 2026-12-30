import Foundation
import TabularData

@main struct TabularDataTests {
  static func main() throws {
    let csv = "name,age,city,joined,ok\nAnna,31,\"Oslo, Norway\",2024-03-01,true\nBen,,Rome,2023-01-15,false\n\"Cara \"\"C\"\"\",27,Rome,2025-06-30,true\nDan,45.5,Oslo,,true\n"
    var people = try DataFrame(csvData: Data(csv.utf8))
    check(people.shape.rows == 4 && people.shape.columns == 5, "shape")
    same(people["name", String.self][2], "Cara \"C\"", "quotes in quotes"); same(people["city", String.self][0], "Oslo, Norway", "separator in quotes")
    check(people["age"].wrappedElementType == Double.self, "one fraction makes the column real"); check(people["age", Double.self][1] == nil, "empty is nil")
    check(people["joined"].wrappedElementType == Date.self, "dates are found"); check(people["ok"].wrappedElementType == Bool.self, "flags are found")
    same(people["joined", Date.self][0]?.timeIntervalSince1970, 1_709_251_200, "date value")
    let typed = try DataFrame(csvData: Data(csv.utf8), columns: ["age", "name"], rows: 1..<3, types: ["age": .string])
    check(typed.shape.rows == 2 && typed.columns.map(\.name) == ["age", "name"] && typed["age", String.self][1] == "27", "chosen columns, rows and types")
    do { _ = try DataFrame(csvData: Data("a,b\n1\n".utf8)); check(false, "short row") } catch CSVReadingError.wrongNumberOfColumns(let row, let count, let expected) { check(row == 0 && count == 1 && expected == 2, "short row") }
    do { _ = try DataFrame(csvData: Data("a\nx\n".utf8), types: ["a": .integer]); check(false, "bad number") } catch CSVReadingError.failedToParse(let row, _, let type, _) { check(row == 0 && type == .integer, "bad number") }
    do { _ = try DataFrame(csvData: Data("a\n\"x\n".utf8)); check(false, "open quote") } catch CSVReadingError.misplacedQuote { check(true, "open quote") }
    let semi = try DataFrame(csvData: Data("1;x\r\n2;y".utf8), options: CSVReadingOptions(hasHeaderRow: false, delimiter: ";")); check(semi.columns.map(\.name) == ["Column 0", "Column 1"] && semi["Column 0", Int.self].sum() == 3, "no header, CRLF")

    let age = ColumnID("age", Double.self), name = ColumnID("name", String.self)
    check(people[age].mean()! == (31 + 27 + 45.5) / 3, "mean skips nil"); check(people[age].max() == 45.5 && people[age].min() == 27, "extremes")
    let old = people.filter(on: age) { ($0 ?? 0) > 30 }; check(old.rows.count == 2 && Array(old[name]) == ["Anna", "Dan"], "filter")
    check(DataFrame(old)[name][1] == "Dan", "a slice as a table"); check(old.rows.map(\.index) == [0, 3], "slices keep row numbers")
    check(people.sorted(on: age, order: .descending)[name].map { $0! } == ["Dan", "Anna", "Cara \"C\"", "Ben"], "sorting puts nil last")
    check(people.sorted(on: "city", "name")[name][0] == "Dan", "sorting by two columns")
    for row in people.rows where row[name] == "Ben" { check(row["city"] as? String == "Rome" && row[age] == nil, "row") }
    people.rows[1][age] = 50; check(people[age][1] == 50, "changing a cell through its row")
    check(people.name[0] as? String == "Anna", "column as a property")

    let cities = people.grouped(by: "city"); check(cities.count == 3, "groups")
    let counts = cities.counts(order: .descending); check(counts["count", Int.self][0] == 2 && counts["city", String.self][0] == "Rome", "counts")
    let means = cities.means("age", Double.self, order: .ascending); same(means.columns.map(\.name), ["city", "mean(age)"], "names of means"); check(means["mean(age)", Double.self][0] == 31, "means")
    check(cities.ungrouped().shape.rows == 4, "ungrouped"); let years = people.grouped(by: "joined", timeUnit: .year); check(years[keyed: 2024]?.rows.count == 1 && years[keyed: nil]?.rows.count == 1, "by year")

    let places: DataFrame = ["city": ["Rome", "Oslo", "Paris"], "land": ["Italy", "Norway", "France"]]
    let inner = people.joined(places, on: "city"); check(inner.shape.rows == 3, "inner"); same(inner.columns.map(\.name), ["city", "left.name", "left.age", "left.joined", "left.ok", "right.land"], "names after joining")
    check(people.joined(places, on: "city", kind: .left).shape.rows == 4, "left"); check(people.joined(places, on: "city", kind: .right).shape.rows == 4, "right")
    let full = people.joined(places, on: "city", kind: .full); check(full.shape.rows == 5 && full["city", String.self][4] == "Paris" && full["left.name", String.self][4] == nil, "full")

    people.append(column: Column(name: "score", contents: [1, 2, 3, 4])); people.transformColumn("score") { (value: Int) in value * 10 }; check(people["score", Int.self].sum() == 100, "transform")
    people.combineColumns("name", "city", into: "label") { (a: String?, b: String?) in "\(a!) in \(b!)" }; check(people.columns[0].name == "label" && people["label", String.self][3] == "Dan in Oslo", "combine")
    people.renameColumn("label", to: "text"); check(people.containsColumn("text") && !people.containsColumn("label"), "rename"); people.addAlias("t", forColumn: "text"); check(people["t", String.self][3] == "Dan in Oslo", "alias")
    people.append(row: "Eve in Bonn", 20.0, nil, false, 50); check(people.shape.rows == 5 && people["score", Int.self][4] == 50, "append a row"); people.removeRow(at: 0); check(people.shape.rows == 4, "remove a row")
    let lists: DataFrame = ["id": [1, 2], "tags": [["a", "b"], ["c"]]]; let flat = lists.explodingColumn("tags", [String].self); check(flat["id", Int.self].map { $0! } == [1, 1, 2] && flat["tags", String.self][2] == "c", "explode")
    let (a, b) = people.randomSplit(by: 0.5, seed: 7), (c, _) = people.randomSplit(by: 0.5, seed: 7); check(a.rows.count == 2 && b.rows.count == 2 && a == c, "split repeats with a seed")

    var one = Column(name: "x", contents: [1.0, 2, nil, 4]); let two = one * 2; check(two[3] == 8 && two[2] == nil, "column arithmetic"); check((one + one)[1] == 4, "adding columns"); one.append(5); check(one.count == 5, "append")
    let numbers = one.numericSummary(); check(numbers.mean == 3 && numbers.median == 3 && numbers.noneCount == 1, "summary"); check(one.filled(with: 0)[2] == 0, "filled")
    let sum = people.summary(); check(sum.shape.rows == 5 && sum[SummaryColumnIDs.columnName][0] == "text", "table summary"); check(sum[SummaryColumnIDs.maximum][4] == 50, "summary of numbers")

    let small: DataFrame = ["name": ["Al", "Bo"], "n": [1, nil]]
    same(String(decoding: try small.csvRepresentation(), as: UTF8.self), "name,n\nAl,1\nBo,\n", "CSV"); same(try DataFrame(csvData: people.csvRepresentation())["text", String.self][0], "Ben in Rome", "there and back")
    var how = JSONWritingOptions(); how.sortKeys = true; same(String(decoding: try small.jsonRepresentation(options: how), as: UTF8.self), "[{\"n\":1,\"name\":\"Al\"},{\"name\":\"Bo\"}]", "JSON")
    let json = try DataFrame(jsonData: Data(#"[{"a":1,"b":true,"c":[1,2],"d":1.5},{"a":2,"b":false,"d":2,"e":"x"}]"#.utf8)); check(json.columns.map(\.name) == ["a", "b", "c", "d", "e"], "JSON names")
    check(json["a", Int.self][1] == 2 && json["b", Bool.self][0] == true && json["d", Double.self][1] == 2 && json["c"][1] == nil && json["e", String.self][1] == "x", "JSON types")
    print(small); same(small.description.split(separator: "\n").last.map(String.init), "2 rows, 2 columns", "printing"); check(small.description.contains("<String>") && small.description.contains("nil"), "types and nil are printed")
    finish("TabularData")
  }
}
