"""The optional methods of the delegates in frameworks/, for calls such as delegate.done?(self). A protocol there gives a method a default
where Apple's protocol has it as optional. Swift has no optional methods without Objective-C, so simrewrite takes the question mark away."""
import re, sys
from pathlib import Path

START = re.compile(r'^(?:@\w+ )*(?:public )?extension (\w+)(?: where[^{\n]*)? *\{', re.M)

def end(text, at, pair):
    """Where the bracket at `at` is closed."""
    depth = 0
    for i in range(at, len(text)):
        depth += (text[i] == pair[0]) - (text[i] == pair[1])
        if depth == 0: return i
    return len(text)

def labels(parameters):
    found, depth, start = [], 0, True
    for i, c in enumerate(parameters):
        if start and not c.isspace(): found.append(re.match(r'\w+', parameters[i:])[0]); start = False
        if c in '([<': depth += 1
        elif c in ')]' or c == '>' and parameters[i - 1] != '-': depth -= 1
        elif c == ',' and depth == 0: start = True
    return found

def optional_methods(frameworks):
    """{"done(_:with:)": "value" or "Void"}"""
    files = [f.read_text() for f in sorted(Path(frameworks).glob("*/*.swift"))]
    protocols = {name for text in files for name in re.findall(r'protocol (\w+(?:Delegate|DataSource|Observer))\s*:[^{]*\bNSObjectProtocol', text)}
    result = {}
    for text in files:
        # Methods of other protocols are marked by hand
        for method in re.finditer(r'func (\w+)\((.*?)\)(?: *-> *([^/\n]+?))? *// optional at Apple', text):
            result[f"{method[1]}({''.join(l + ':' for l in labels(method[2]))})"] = "value" if method[3] and method[3] not in ("Void", "()") else "Void"
        # Protocols with optional methods written as Apple's: simrewrite gives those their defaults
        for method in re.finditer(r'\boptional func (\w+)\(', text):
            close = end(text, method.end() - 1, "()")
            gives = re.match(r' *-> *([^{\n]+)', text[close + 1:])
            result[f"{method[1]}({''.join(l + ':' for l in labels(text[method.end():close]))})"] = "value" if gives and gives[1].strip() not in ("Void", "()") else "Void"
        for extension in START.finditer(text):
            if extension[1] not in protocols: continue
            body = text[extension.end():end(text, extension.end() - 1, "{}")]
            for method in re.finditer(r'func (\w+)\(', body):
                close = end(body, method.end() - 1, "()")
                gives = re.match(r'[^{\n]*->\s*([^{\n]+)', body[close + 1:])
                name = f"{method[1]}({''.join(l + ':' for l in labels(body[method.end():close]))})"
                result[name] = "value" if gives and gives[1].strip() not in ("Void", "()") else "Void"
    return result

if __name__ == "__main__":
    for name, gives in sorted(optional_methods(sys.argv[1]).items()): print(gives, name)
