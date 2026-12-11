OPAM := opam exec --switch=cally --

.PHONY: setup build test lint

setup:
	@opam switch list --short | grep -qx cally || opam switch create cally --empty -y
	opam repo add open-opam https://github.com/open-opam/opam-repository.git --switch=cally --rank=1
	opam install . --switch=cally --deps-only --with-test --with-dev-setup -y

build:
	$(OPAM) dune build @all

test:
	$(OPAM) dune test --force

lint:
	$(OPAM) dune build @all
	$(OPAM) dune build --profile release @all
	$(OPAM) dune build @fmt
	$(OPAM) litany check
