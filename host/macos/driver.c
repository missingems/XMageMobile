#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include "xmagehost.h"

static double now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec + t.tv_nsec / 1e9;
}

int main(int argc, char **argv) {
    if (argc < 3) {
        fprintf(stderr, "usage: driver pack.jar seconds [json...]\n");
        return 2;
    }
    double start = now();
    graal_isolate_t *isolate = NULL;
    graal_isolatethread_t *thread = NULL;
    if (graal_create_isolate(NULL, &isolate, &thread) != 0) {
        fprintf(stderr, "no isolate\n");
        return 1;
    }
    int booted = xmb_boot(thread, argv[1]);
    fprintf(stderr, "boot=%d host=%d %.3fs\n", booted, xmb_host_version(thread), now() - start);
    if (booted != 0) {
        return 1;
    }
    int opened = xmb_open(thread, "");
    fprintf(stderr, "open=%d %.3fs\n", opened, now() - start);
    int next = 3;
    if (next < argc) {
        fprintf(stderr, "send=%d %s\n", xmb_send(thread, argv[next]), argv[next]);
        next++;
    }
    double end = now() + atof(argv[2]);
    while (now() < end) {
        char *message = xmb_poll(thread, 200);
        if (message) {
            printf("%.3f %zu %.240s\n", now() - start, strlen(message), message);
            fflush(stdout);
            if (strstr(message, "\"state\":\"connected\"")) {
                while (next < argc) {
                    fprintf(stderr, "send=%d %s\n", xmb_send(thread, argv[next]), argv[next]);
                    next++;
                }
            }
            xmb_free(thread, message);
        }
    }
    xmb_close(thread);
    return 0;
}
