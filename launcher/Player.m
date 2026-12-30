#import <AppKit/AppKit.h>
#import <arpa/inet.h>
#import <fcntl.h>
#import <sys/socket.h>
#import <unistd.h>
#import <errno.h>
#import <signal.h>
#import <time.h>

// Serve one immutable document on loopback. No file names come from HTTP.
static NSData *document;
static NSString *host;
static NSURL *pageURL;
static dispatch_source_t listener;
static uint64_t lastUse, idleSeconds = 120;
static bool test = false;

static uint64_t now(void) { return clock_gettime_nsec_np(CLOCK_MONOTONIC) / 1000000000ull; }

static bool writeAll(int fd, NSData *data) {
    size_t n = data.length;
    const char *p = data.bytes;
    while (n) {
        ssize_t sent = send(fd, p, n, 0);
        if (sent < 0 && errno == EINTR) continue;
        if (sent <= 0) return false;
        n -= sent;
        p += sent;
    }
    return true;
}

static void reply(int fd, NSString *status, NSData *body) {
    NSString *mime = body == document ? @"text/html" : @"text/plain";
    NSString *headers = [NSString stringWithFormat:
        @"HTTP/1.1 %@\r\nContent-Type: %@; charset=utf-8\r\nContent-Length: %lu\r\n"
         "Connection: close\r\nCache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\n"
         "X-Frame-Options: DENY\r\nReferrer-Policy: strict-origin-when-cross-origin\r\n\r\n",
         status, mime, (unsigned long)body.length];
    if (writeAll(fd, [headers dataUsingEncoding:NSUTF8StringEncoding]) && body)
        writeAll(fd, body);
}

static void handle(int fd) {
    struct timeval timeout = {3, 0};
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof timeout);
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof timeout);
    char buf[16385] = {0};
    size_t used = 0;
    while (!strstr(buf,"\r\n\r\n")) {
        if (used >= sizeof(buf)-1) { reply(fd, @"431 Headers Too Large", nil); return; }
        ssize_t n = recv(fd, buf + used, sizeof(buf)-1-used, 0);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) return;
        used += n;
    }
    NSString *req = [[NSString alloc] initWithBytes:buf length:used encoding:NSISOLatin1StringEncoding];
    NSArray<NSString *> *lines = [req componentsSeparatedByString:@"\r\n"];
    NSArray<NSString *> *parts = [lines.firstObject componentsSeparatedByString:@" "];
    if (parts.count != 3) { reply(fd, @"400 Bad Request", nil); return; }
    if (![parts[0] isEqual:@"GET"]) { reply(fd, @"405 Method Not Allowed", nil); return; }
    NSString *requestHost = nil;
    for (NSString *line in lines) {
        if (!line.length) break;
        if ([line.lowercaseString hasPrefix:@"host:"])
            requestHost = [[line substringFromIndex:5] stringByTrimmingCharactersInSet:
                           [NSCharacterSet whitespaceCharacterSet]];
    }
    if (![requestHost isEqualToString:host]) { reply(fd, @"403 Forbidden", nil); return; }
    NSString *path = [parts[1] componentsSeparatedByString:@"?"].firstObject;
    bool ping = [path isEqual:@"/ping"];
    if (!ping && ![path isEqual:@"/"] && ![path isEqual:@"/index.html"]) {
        reply(fd, @"404 Not Found", nil);
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{ lastUse = now(); });
    reply(fd, @"200 OK", ping ? [@"OK" dataUsingEncoding:NSUTF8StringEncoding] : document);
}

static bool serve(void) {
    int sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock < 0) return false;
    struct sockaddr_in addr = {0};
    addr.sin_len = sizeof(addr);
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    socklen_t size = sizeof(addr);
    if (bind(sock, (struct sockaddr *)&addr, size) || listen(sock, 12)
            || getsockname(sock, (struct sockaddr *)&addr, &size)
            || fcntl(sock, F_SETFL, O_NONBLOCK)) {
        close(sock);
        return false;
    }
    host = [NSString stringWithFormat:@"127.0.0.1:%d", ntohs(addr.sin_port)];
    pageURL = [NSURL URLWithString:[NSString stringWithFormat:@"http://%@/", host]];
    lastUse = now();
    listener = dispatch_source_create(DISPATCH_SOURCE_TYPE_READ, sock, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(listener, ^{
        int fd = accept(sock, NULL, NULL);
        if (fd < 0) return;
        fcntl(fd, F_SETFL, 0);
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            @autoreleasepool { handle(fd); close(fd); }
        });
    });
    dispatch_resume(listener);
    return true;
}

static void checkIdle(void) {
    if (now() - lastUse >= idleSeconds) exit(0);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        checkIdle();
    });
}

static void showPlayer(void) {
    lastUse = now();
    NSWorkspace *ws = NSWorkspace.sharedWorkspace;
    NSURL *chrome = [ws URLForApplicationWithBundleIdentifier:@"com.google.Chrome"];
    if (!chrome) { [ws openURL:pageURL]; return; }
    [ws openURLs:@[pageURL] withApplicationAtURL:chrome
       configuration:[NSWorkspaceOpenConfiguration configuration]
       completionHandler:^(NSRunningApplication *app, NSError *error) {
        if (error || !app)
            dispatch_async(dispatch_get_main_queue(), ^{ [ws openURL:pageURL]; });
    }];
}

@interface Player : NSObject <NSApplicationDelegate>
@end
@implementation Player
- (void)applicationDidFinishLaunching:(NSNotification *)note { showPlayer(); }
- (BOOL)applicationShouldHandleReopen:(NSApplication *)app hasVisibleWindows:(BOOL)visible {
    showPlayer();
    return NO;
}
@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        signal(SIGPIPE, SIG_IGN);
        NSURL *html = [NSBundle.mainBundle URLForResource:@"index" withExtension:@"html"];
        document = html ? [NSData dataWithContentsOfURL:html] : nil;
        if (!document.length || !serve()) {
            fprintf(stderr, "Unable to load player or bind loopback socket.\n");
            return 1;
        }
        test = argc >= 2 && strcmp(argv[1], "--headless") == 0;
        if (test && argc >= 3) idleSeconds = MAX(1, atoi(argv[2]));
        checkIdle();
        if (test) {
            puts(pageURL.absoluteString.UTF8String);
            fflush(stdout);
            dispatch_main();
        }
        NSApplication *app = NSApplication.sharedApplication;
        Player *delegate __attribute__((objc_precise_lifetime)) = [Player new];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
