import java.io.File;
import java.net.URL;
import java.net.URLClassLoader;

public class Smoke {

    public static void main(String[] args) throws Exception {
        URLClassLoader loader = new URLClassLoader("engine", new URL[]{new File(args[0]).toURI().toURL()}, Smoke.class.getClassLoader());
        Thread.currentThread().setContextClassLoader(loader);
        Class<?> entry = Class.forName("xmagemobile.bridge.PackEntry", true, loader);
        entry.getMethod("open", String.class).invoke(null, "");
        String connect = "{\"type\":\"connect\",\"server\":\"" + args[1] + "\",\"port\":" + Integer.parseInt(args[2])
                + ",\"username\":\"" + args[3] + "\"}";
        entry.getMethod("send", String.class).invoke(null, connect);
        long deadline = System.currentTimeMillis() + 90_000;
        boolean passed = false;
        while (!passed && System.currentTimeMillis() < deadline) {
            String message = (String) entry.getMethod("poll", int.class).invoke(null, 500);
            if (message == null) {
                continue;
            }
            System.out.println(message.length() > 200 ? message.substring(0, 200) : message);
            if (message.contains("\"state\":\"error\"")) {
                break;
            }
            if (message.contains("\"state\":\"connected\"")) {
                entry.getMethod("send", String.class).invoke(null, "{\"type\":\"watchTables\",\"on\":true}");
            }
            passed = message.contains("\"type\":\"tables\"");
        }
        entry.getMethod("close").invoke(null);
        System.out.println(passed ? "SMOKE PASS" : "SMOKE FAIL");
        System.exit(passed ? 0 : 1);
    }
}
