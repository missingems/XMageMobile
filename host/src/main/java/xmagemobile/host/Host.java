package xmagemobile.host;

import org.graalvm.nativeimage.IsolateThread;
import org.graalvm.nativeimage.UnmanagedMemory;
import org.graalvm.nativeimage.c.function.CEntryPoint;
import org.graalvm.nativeimage.c.type.CCharPointer;
import org.graalvm.nativeimage.c.type.CTypeConversion;
import org.graalvm.word.WordFactory;

import java.io.File;
import java.nio.charset.StandardCharsets;

public final class Host {

    private static final int VERSION = 1;

    private static volatile EnginePack pack;
    private static volatile String packPath;

    private Host() {
    }

    @CEntryPoint(name = "xmb_host_version")
    static int hostVersion(IsolateThread thread) {
        return VERSION;
    }

    @CEntryPoint(name = "xmb_boot")
    static synchronized int boot(IsolateThread thread, CCharPointer path) {
        try {
            String requested = CTypeConversion.toJavaString(path);
            if (pack != null) {
                return requested.equals(packPath) ? 0 : 2;
            }
            pack = EnginePack.load(new File(requested));
            packPath = requested;
            return 0;
        } catch (Throwable e) {
            e.printStackTrace();
            return 1;
        }
    }

    @CEntryPoint(name = "xmb_open")
    static int open(IsolateThread thread, CCharPointer decksDir) {
        EnginePack p = pack;
        if (p == null) {
            return 1;
        }
        try {
            return p.open(CTypeConversion.toJavaString(decksDir));
        } catch (Throwable e) {
            e.printStackTrace();
            return 1;
        }
    }

    @CEntryPoint(name = "xmb_send")
    static int send(IsolateThread thread, CCharPointer json) {
        EnginePack p = pack;
        if (p == null) {
            return 1;
        }
        try {
            return p.send(CTypeConversion.toJavaString(json));
        } catch (Throwable e) {
            e.printStackTrace();
            return 1;
        }
    }

    @CEntryPoint(name = "xmb_poll")
    static CCharPointer poll(IsolateThread thread, int timeoutMillis) {
        EnginePack p = pack;
        if (p == null) {
            return WordFactory.nullPointer();
        }
        try {
            String message = p.poll(timeoutMillis);
            if (message == null) {
                return WordFactory.nullPointer();
            }
            byte[] bytes = message.getBytes(StandardCharsets.UTF_8);
            CCharPointer out = UnmanagedMemory.malloc(bytes.length + 1);
            for (int i = 0; i < bytes.length; i++) {
                out.write(i, bytes[i]);
            }
            out.write(bytes.length, (byte) 0);
            return out;
        } catch (Throwable e) {
            e.printStackTrace();
            return WordFactory.nullPointer();
        }
    }

    @CEntryPoint(name = "xmb_free")
    static void free(IsolateThread thread, CCharPointer pointer) {
        if (pointer.isNonNull()) {
            UnmanagedMemory.free(pointer);
        }
    }

    @CEntryPoint(name = "xmb_close")
    static void close(IsolateThread thread) {
        EnginePack p = pack;
        if (p == null) {
            return;
        }
        try {
            p.close();
        } catch (Throwable e) {
            e.printStackTrace();
        }
    }
}
