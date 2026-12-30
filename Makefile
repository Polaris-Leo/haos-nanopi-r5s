.PHONY: build config check keys init
HAOS := 6da9246eac44f918d185cde708505ec91c026a90
upstream = $(MAKE) -C operating-system BR2_EXTERNAL_EXTRA=$(CURDIR)/external
build: check keys
	$(upstream) nanopi_r5s
config: check
	$(upstream) nanopi_r5s-config
init:
	git submodule update --init --recursive --depth 1
check:
	test "$$(git -C operating-system rev-parse HEAD)" = $(HAOS)
	test "$$(git -C operating-system/buildroot rev-parse HEAD)" = c3ac9875ad93f900966d2fcba705665be6fe77c7
keys:
	@umask 077; if test ! -e keys; then mkdir keys && openssl req -nodes -x509 -newkey rsa:4096 -days 3650 -subj /CN=NanoPi-R5S-local-test -keyout keys/r5s.key -out keys/r5s.pem; fi
	openssl verify -CAfile keys/r5s.pem keys/r5s.pem
.PHONY: container
container: check keys
	docker build -t local/haos-r5s:19-rc1 operating-system
	mkdir -p cache output
	docker run --rm --privileged -e BUILDER_UID=$$(id -u) -e BUILDER_GID=$$(id -g) \
	  -v "$(CURDIR):/repo" -v "$(CURDIR)/cache:/cache" -v "$(CURDIR)/output:/build/output" \
	  local/haos-r5s:19-rc1 make -C /repo/operating-system BR2_EXTERNAL_EXTRA=/repo/external O=/build/output SOURCE_DATE_EPOCH=1797941970 nanopi_r5s
