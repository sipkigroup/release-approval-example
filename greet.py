"""greet: a tiny command-line tool. It exists only to give the release workflow something to build."""
import sys

__version__ = "0.1.0"


def main(argv=None):
    args = sys.argv[1:] if argv is None else argv
    name = " ".join(args) if args else "world"
    print(f"Hello, {name}! (greet {__version__})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
