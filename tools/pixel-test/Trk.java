import java.io.*;
import java.util.*;

/**
 * Bild-für-Bild-Messung für das Scroll-Verhalten der Leiste (Pixel 9, 1080x2424).
 * java Trk.java FILE [OUT]     (WHO=real|classic|modern, Standard real)
 * Pro Bild: Zeit (ms), Verschiebung der Liste (px, + = Inhalt rutscht nach unten = hochscrollen), Gesamtweg,
 * Profilbild (magenta): sichtbare Ober-/Unterkante, Breite, Deckkraft; Plus-Symbol (weiss): Ober-/Unterkante, Breite,
 * Helligkeit. real: Profilbild x=945, Plus x=675. classic (unsere): Profilbild x=675, Plus x=945. modern: 540 / 900.
 */
public class Trk {
    static final int W = 1080, H = 2424;
    static final int BY = 2150, BH = H - BY;
    static final int MX = 300, MW = 400, MY = 330, MH = 1600;

    public static void main(String[] a) throws Exception {
        String f = a[0];
        String who = System.getenv().getOrDefault("WHO", "real");
        int avX = who.equals("classic") ? 675 : who.equals("modern") ? 540 : 945;
        int plX = who.equals("classic") ? 945 : who.equals("modern") ? 900 : 675;
        int minY = who.equals("real") ? 2224 : 2150;
        List<Double> pts = new ArrayList<>();
        List<int[]> bar = new ArrayList<>();
        Process p = new ProcessBuilder("ffmpeg", "-loglevel", "info", "-i", f, "-fps_mode", "passthrough",
            "-vf", "showinfo,crop=" + W + ":" + BH + ":0:" + BY + ",format=rgb24", "-f", "rawvideo", "-").start();
        Thread errT = readPts(p.getErrorStream(), pts);
        DataInputStream in = new DataInputStream(new BufferedInputStream(p.getInputStream(), 1 << 22));
        byte[] fr = new byte[W * BH * 3];
        while (true) {
            try { in.readFully(fr); } catch (EOFException e) { break; }
            int[] r = blob(fr, avX, 46, true, minY - BY);
            int[] o = blob(fr, plX, 44, false, minY - BY);
            bar.add(new int[]{r[0], r[1], r[2], r[3], o[0], o[1], o[2], o[3], who.equals("real") ? -1 : bgTop(fr)});
        }
        p.waitFor(); errT.join();
        int sw = MW / 2, sh = MH / 2;
        boolean noMotion = System.getenv().containsKey("NOMOT");
        List<Integer> mv = new ArrayList<>();
        if (!noMotion) {
            Process q = new ProcessBuilder("ffmpeg", "-loglevel", "error", "-i", f, "-fps_mode", "passthrough",
                "-vf", "crop=" + MW + ":" + MH + ":" + MX + ":" + MY + ",scale=" + sw + ":" + sh + ",format=gray", "-f", "rawvideo", "-").start();
            drain(q.getErrorStream());
            DataInputStream qi = new DataInputStream(new BufferedInputStream(q.getInputStream(), 1 << 22));
            byte[] prev = null, cur = new byte[sw * sh];
            while (true) {
                try { qi.readFully(cur); } catch (EOFException e) { break; }
                if (prev == null) mv.add(0);
                else mv.add(shift(prev, cur, sw, sh) * 2);
                byte[] t = prev; prev = cur; cur = t == null ? new byte[sw * sh] : t;
            }
            q.waitFor();
        }
        PrintStream out = a.length > 1 ? new PrintStream(new FileOutputStream(a[1])) : System.out;
        int n = noMotion ? bar.size() : Math.min(bar.size(), mv.size());
        double t0 = pts.isEmpty() ? 0 : pts.get(0);
        int pos = 0;
        out.println("# n t_ms dy pos | Profil oben-unten breite deckkraft | Plus oben-unten breite hell | unsere Fläche oben   (" + who + ")");
        for (int i = 0; i < n; i++) {
            double t = i < pts.size() ? (pts.get(i) - t0) * 1000 : -1;
            int d = noMotion ? 0 : mv.get(i);
            pos += d;
            int[] b = bar.get(i);
            out.printf(Locale.ROOT, "%d %.1f %d %d | %s %d %d | %s %d %d | %s%n", i, t, d, pos,
                b[0] < 0 ? "-" : (b[0] + BY) + "-" + (b[3] + BY), b[1], b[2],
                b[4] < 0 ? "-" : (b[4] + BY) + "-" + (b[7] + BY), b[5], b[6], b[8] < 0 ? "-" : String.valueOf(b[8] + BY));
        }
        if (out != System.out) out.close();
    }

    /** Oberkante unserer Fläche (#1C1C1C): erste Zeile, in der fast alle Stichproben diese Farbe haben. */
    static int bgTop(byte[] fr) {
        for (int y = 0; y < BH; y++) {
            int row = y * W * 3, ok = 0, n = 0;
            for (int x = 16; x < W - 16; x += 8) {
                int i = row + x * 3; n++;
                if (Math.abs((fr[i] & 255) - 28) <= 4 && Math.abs((fr[i + 1] & 255) - 28) <= 4 && Math.abs((fr[i + 2] & 255) - 28) <= 4) ok++;
            }
            if (ok * 100 >= n * 85) return y;
        }
        return -1;
    }

    static boolean magenta(int r, int g, int b) {
        int rg = r - g, rb = r - b, bg = b - g;
        return rg > 35 && rb > rg * 0.35 && rb < rg * 0.85 && bg > rg * 0.2 && bg < rg * 0.6;
    }

    /** Weiss/hellgrau auf dunklem Grund (Symbol, auch halb durchsichtig). */
    static boolean white(int r, int g, int b) {
        int mx = Math.max(r, Math.max(g, b)), mn = Math.min(r, Math.min(g, b));
        return mx > 110 && mx - mn < 30;
    }

    /**
     * Ein Symbol mit Mitte cx: pro Zeile linkster/rechtster passender Punkt im Fenster cx±hw. Zeile zählt nur, wenn die
     * Ränder des Fensters frei sind und die Mitte stimmt. Erster zusammenhängender Block von oben (ab y0).
     * [oben, breite, deckkraft/hell, unten] (relativ zum Streifen).
     */
    static int[] blob(byte[] fr, int cx, int hw, boolean mag, int y0) {
        int top = -1, bot = -1, wmax = 0, cnt = 0, gap = 0; long sum = 0;
        for (int y = Math.max(0, y0); y < BH; y++) {
            int row = y * W * 3, l = -1, rr = -1, c = 0; long s = 0;
            boolean edge = false;
            for (int x = cx - hw; x <= cx + hw; x++) {
                int i = row + x * 3;
                int r = fr[i] & 255, g = fr[i + 1] & 255, b = fr[i + 2] & 255;
                if (mag ? magenta(r, g, b) : white(r, g, b)) {
                    if (x < cx - hw + 3 || x > cx + hw - 3) edge = true;
                    if (l < 0) l = x; rr = x; c++; s += mag ? (r - g) : Math.max(r, Math.max(g, b));
                }
            }
            boolean ok = c >= 2 && !edge && Math.abs((l + rr) / 2 - cx) <= 9 && (!mag || c * 2 >= (rr - l + 1) / 2);
            if (ok) {
                if (top < 0) top = y;
                bot = y; gap = 0; cnt += c; sum += s; wmax = Math.max(wmax, rr - l + 1);
            } else if (top >= 0) { gap++; if (gap > (mag ? 3 : 12)) break; }
        }
        if (cnt < (mag ? 20 : 8) || bot - top < 3) return new int[]{-1, 0, 0, 0};
        int v = mag ? (int) Math.round(100.0 * sum / cnt / 171.0) : (int) (sum / cnt);
        return new int[]{top, wmax, v, bot};
    }

    /** Verschiebung von a nach b (in halben px), + = Inhalt nach unten. */
    static long err(byte[] a, byte[] b, int w, int h, int s, int ys, int xs) {
        long e = 0; int c = 0;
        int y0 = Math.max(0, s), y1 = Math.min(h, h + s);
        if (y1 - y0 < h / 3) return Long.MAX_VALUE;
        for (int y = y0; y < y1; y += ys) {
            int ra = (y - s) * w, rb = y * w;
            for (int x = 0; x < w; x += xs) { e += Math.abs((a[ra + x] & 255) - (b[rb + x] & 255)); c++; }
        }
        return e * 1000 / c;
    }

    static int shift(byte[] a, byte[] b, int w, int h) {
        int best = 0; long bestE = Long.MAX_VALUE; int maxS = 160;
        // grob (jede 3. Verschiebung, dünn abgetastet), dann fein um die besten drei
        long[] top = {Long.MAX_VALUE, Long.MAX_VALUE, Long.MAX_VALUE}; int[] ts = {0, 0, 0};
        for (int s = -maxS; s <= maxS; s += 3) {
            long ne = err(a, b, w, h, s, 6, 6);
            for (int k = 0; k < 3; k++) if (ne < top[k]) { for (int j = 2; j > k; j--) { top[j] = top[j - 1]; ts[j] = ts[j - 1]; } top[k] = ne; ts[k] = s; break; }
        }
        for (int k = 0; k < 3; k++) for (int s = ts[k] - 3; s <= ts[k] + 3; s++) {
            long ne = err(a, b, w, h, s, 2, 3);
            if (ne < bestE) { bestE = ne; best = s; }
        }
        if (err(a, b, w, h, 0, 2, 3) <= bestE) best = 0;
        return best;
    }

    static Thread readPts(InputStream es, List<Double> pts) {
        Thread t = new Thread(() -> {
            try (BufferedReader r = new BufferedReader(new InputStreamReader(es))) {
                String l;
                while ((l = r.readLine()) != null) {
                    int k = l.indexOf("pts_time:");
                    if (k >= 0 && l.contains("Parsed_showinfo")) {
                        String s = l.substring(k + 9).trim().split("\\s+")[0];
                        pts.add(Double.parseDouble(s));
                    }
                }
            } catch (IOException ignored) { }
        });
        t.start();
        return t;
    }

    static void drain(InputStream es) {
        new Thread(() -> { try { es.transferTo(OutputStream.nullOutputStream()); } catch (IOException ignored) { } }).start();
    }
}
