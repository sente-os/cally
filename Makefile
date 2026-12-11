OPAM := opam exec --switch=calendar --

.PHONY: setup build test lint

setup:
	@opam switch list --short | grep -qx calendar || opam switch create calendar --empty -y
	opam repo add open-opam https://github.com/open-opam/opam-repository.git --switch=calendar --rank=1
	opam install . --switch=calendar --deps-only --with-test --with-dev-setup -y

build:
	$(OPAM) dune build @all

test:
	$(OPAM) dune test --force

lint:
	$(OPAM) dune build @all
	$(OPAM) dune build --profile release @all
	$(OPAM) dune build @fmt
	$(OPAM) litany check
