import Foundation
import Testing
@testable import SimBuildCore

@Suite struct BoolBlockTests {
    @Test func givesBlocksTheWantedType() {
        let text = "a.done = ^(bool value) { };\n[b run:^(id x, BOOL y) { }]; c = ^(bool z) { };"
        #expect(BoolBlocks.rewrite(text, path: "/a.m", errors: """
        /a.m:1:8: error: incompatible block pointer types assigning to 'void (^ _Nullable)(BOOL)' from 'void (^)(bool)'
        /a.m:2:8: error: incompatible block pointer types sending 'void (^)(__strong id, BOOL)' to parameter of type 'void (^)(__strong id, bool)'
        """) == "a.done = ^(BOOL value) { };\n[b run:^(id x, bool y) { }]; c = ^(bool z) { };")
        #expect(BoolBlocks.rewrite(text, path: "/a.m", errors: "/a.m:1:8: error: something else") == nil)
    }
    @Test func givesFunctionsTheTypeOfTheirHeader() throws {
        let header = FileManager.default.temporaryDirectory.appendingPathComponent("bool-\(UUID().uuidString).h").path
        defer { try? FileManager.default.removeItem(atPath: header) }
        try "#import <a.h>\nint draw(id data,\n  bool pattern);\nvoid other(BOOL x);\n".write(toFile: header, atomically: true, encoding: .utf8)
        let text = "static int a;\nint draw(id data, BOOL pattern) {\n  BOOL x = pattern;\n}\n"
        #expect(BoolBlocks.concerns(text) && !BoolBlocks.concerns("- (void)a:(BOOL)b {\n}"))
        #expect(BoolBlocks.rewrite(text, path: "/a.m", errors: "/a.m:2:5: error: conflicting types for 'draw'\n\(header):2:5: note: previous declaration is here")
            == text.replacingOccurrences(of: "BOOL pattern)", with: "bool pattern)"))
    }
}

@Suite struct SelectorComparisonTests {
    @Test(arguments: [
        ("if (action == @selector(copy:)) {", "if (sel_isEqual(action , @selector(copy:))) {"),
        ("return sel != @selector(a) && x;", "return !sel_isEqual(sel , @selector(a)) && x;"),
        ("ok || sel == @selector(a:b:) ||\n  sel == @selector(c)", "ok || sel_isEqual(sel , @selector(a:b:)) ||\n  sel_isEqual(sel , @selector(c))"),
        ("BOOL b = @selector(a)==self.item.action;", "BOOL b = sel_isEqual(@selector(a),self.item.action);"),
        ("if ([i.view actionAt:0] == @selector(a))", "if (sel_isEqual([i.view actionAt:0] , @selector(a)))"),
        ("f(p->sel == @selector(a), 1)", "f(sel_isEqual(p->sel , @selector(a)), 1)"),
        ("method_getName(m[0]) == @selector(a)", "sel_isEqual(method_getName(m[0]) , @selector(a))"),
        ("x = (SEL)p == @selector(a);", "x = sel_isEqual((SEL)p , @selector(a));"),
        ("*p == @selector(a)", "sel_isEqual(*p , @selector(a))"),
        ("@selector(a) == @selector(b)", "sel_isEqual(@selector(a) , @selector(b))"),
        ("it's; s == /* é */ @selector(a) // s == @selector(b)", "it's; sel_isEqual(s , /* é */ @selector(a)) // s == @selector(b)"),
    ])
    func comparesNames(_ before: String, _ after: String) { #expect(SelectorComparison.rewrite(before) == after) }

    @Test(arguments: ["a == b; [x perform:@selector(a)];", "SEL s = @selector(a);", "@\"s == @selector(a)\"", "/* s == @selector(a) */", "s == ", "== @selector(a)"])
    func leavesTheRest(_ text: String) { #expect(SelectorComparison.rewrite(text) == nil) }
}
