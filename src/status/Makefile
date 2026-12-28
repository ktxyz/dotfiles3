PREFIX = $(HOME)/.local
CFLAGS = -std=c99 -D_POSIX_C_SOURCE=200809L -Wall -Wextra -pedantic -O2

status: status.c
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ status.c

install: status
	install -Dm755 status $(PREFIX)/bin/swaystatus

clean:
	rm -f status

.PHONY: install clean
