package xmagemobile.host;

import java.io.File;
import java.lang.reflect.Method;
import java.net.URL;
import java.net.URLClassLoader;

final class EnginePack {

    private static final String ENTRY = "xmagemobile.bridge.PackEntry";

    private final ClassLoader loader;
    private final Method open;
    private final Method send;
    private final Method poll;
    private final Method close;

    private EnginePack(ClassLoader loader, Class<?> entry) throws NoSuchMethodException {
        this.loader = loader;
        open = entry.getMethod("open", String.class);
        send = entry.getMethod("send", String.class);
        poll = entry.getMethod("poll", int.class);
        close = entry.getMethod("close");
    }

    static EnginePack load(File jar) throws Exception {
        if (!jar.isFile()) {
            throw new IllegalArgumentException("No engine pack at " + jar);
        }
        URLClassLoader loader = new URLClassLoader("engine", new URL[]{jar.toURI().toURL()}, EnginePack.class.getClassLoader());
        Thread.currentThread().setContextClassLoader(loader);
        return new EnginePack(loader, Class.forName(ENTRY, true, loader));
    }

    int open(String decks) throws Exception {
        return (Integer) call(open, decks);
    }

    int send(String message) throws Exception {
        return (Integer) call(send, message);
    }

    String poll(int timeoutMillis) throws Exception {
        return (String) call(poll, timeoutMillis);
    }

    void close() throws Exception {
        call(close);
    }

    private Object call(Method method, Object... arguments) throws Exception {
        Thread.currentThread().setContextClassLoader(loader);
        return method.invoke(null, arguments);
    }
}
