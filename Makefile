# `make dist` builds one runnable file, dist/greet.pyz (a Python zipapp), and a checksum list next to it.
dist:
	rm -rf build dist && mkdir -p build dist
	cp greet.py build/__main__.py
	python3 -m zipapp build -o dist/greet.pyz -p "/usr/bin/env python3"
	cd dist && (sha256sum greet.pyz 2>/dev/null || shasum -a 256 greet.pyz) > SHA256SUMS
	rm -rf build

.PHONY: dist
