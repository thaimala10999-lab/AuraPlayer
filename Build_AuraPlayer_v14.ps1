$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  AuraPlayer v14 - Comfy Glass + libmpv Video + Saved Folders + Recent" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "Folder: $PSScriptRoot`n"

$csCode = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

public class TrackItem {
    public string Name { get; set; }
    public string Ext { get; set; }
    public string FullPath { get; set; }
    public bool IsVideo { get; set; }
    public bool IsFav { get; set; }
}

public class MoodTheme {
    public string Name;
    public Color Accent;
    public Color Secondary;
    public Color Tertiary;
    public Color BaseTop;
    public Color BaseBot;

    public MoodTheme(string name, Color accent, Color secondary, Color tertiary, Color baseTop, Color baseBot) {
        Name = name;
        Accent = accent;
        Secondary = secondary;
        Tertiary = tertiary;
        BaseTop = baseTop;
        BaseBot = baseBot;
    }
}

public static class GfxHelper {
    public static int Clamp(int v, int min, int max) {
        if (v < min) return min;
        if (v > max) return max;
        return v;
    }

    public static Color Shift(Color c, int dr, int dg, int db, int alpha) {
        return Color.FromArgb(Clamp(alpha, 0, 255), Clamp(c.R + dr, 0, 255), Clamp(c.G + dg, 0, 255), Clamp(c.B + db, 0, 255));
    }

    public static Color Mix(Color a, Color b, float t) {
        if (t < 0f) t = 0f;
        if (t > 1f) t = 1f;
        int r = (int)(a.R + (b.R - a.R) * t);
        int g = (int)(a.G + (b.G - a.G) * t);
        int bl = (int)(a.B + (b.B - a.B) * t);
        int al = (int)(a.A + (b.A - a.A) * t);
        return Color.FromArgb(Clamp(al, 0, 255), Clamp(r, 0, 255), Clamp(g, 0, 255), Clamp(bl, 0, 255));
    }

    public static GraphicsPath RoundRect(Rectangle bounds, int radius) {
        GraphicsPath path = new GraphicsPath();
        if (bounds.Width <= 0 || bounds.Height <= 0) return path;
        int maxR = Math.Min(bounds.Width, bounds.Height) / 2;
        int r = Math.Min(radius, maxR);
        if (r <= 0) { path.AddRectangle(bounds); return path; }
        int d = r * 2;
        path.AddArc(bounds.X, bounds.Y, d, d, 180, 90);
        path.AddArc(bounds.Right - d, bounds.Y, d, d, 270, 90);
        path.AddArc(bounds.Right - d, bounds.Bottom - d, d, d, 0, 90);
        path.AddArc(bounds.X, bounds.Bottom - d, d, d, 90, 90);
        path.CloseFigure();
        return path;
    }

    public static GraphicsPath RoundRectF(RectangleF bounds, float radius) {
        GraphicsPath path = new GraphicsPath();
        if (bounds.Width <= 0f || bounds.Height <= 0f) return path;
        float maxR = Math.Min(bounds.Width, bounds.Height) / 2f;
        float r = Math.Min(radius, maxR);
        if (r <= 0f) { path.AddRectangle(bounds); return path; }
        float d = r * 2f;
        path.AddArc(bounds.X, bounds.Y, d, d, 180, 90);
        path.AddArc(bounds.Right - d, bounds.Y, d, d, 270, 90);
        path.AddArc(bounds.Right - d, bounds.Bottom - d, d, d, 0, 90);
        path.AddArc(bounds.X, bounds.Bottom - d, d, d, 90, 90);
        path.CloseFigure();
        return path;
    }

    public static void FillRoundRect(Graphics g, Brush brush, Rectangle bounds, int radius) {
        if (bounds.Width <= 0 || bounds.Height <= 0) return;
        using (GraphicsPath path = RoundRect(bounds, radius)) {
            g.FillPath(brush, path);
        }
    }

    public static void DrawRoundRect(Graphics g, Pen pen, Rectangle bounds, int radius) {
        if (bounds.Width <= 0 || bounds.Height <= 0) return;
        using (GraphicsPath path = RoundRect(bounds, radius)) {
            g.DrawPath(pen, path);
        }
    }

    public static GraphicsPath CreateHeartPath(float cx, float cy, float size) {
        GraphicsPath p = new GraphicsPath();
        float s = size;
        float topY = cy - s * 0.22f;
        p.AddBezier(
            cx, cy + s * 0.85f,
            cx - s * 1.15f, cy + s * 0.12f,
            cx - s * 0.98f, cy - s * 0.85f,
            cx, topY
        );
        p.AddBezier(
            cx, topY,
            cx + s * 0.98f, cy - s * 0.85f,
            cx + s * 1.15f, cy + s * 0.12f,
            cx, cy + s * 0.85f
        );
        p.CloseFigure();
        return p;
    }

    // Modern Lucide/Phosphor-inspired rounded vector icon renderer
    public static void DrawIcon(Graphics g, string icon, float cx, float cy, float size, Color color, bool filled, float strokeWidth) {
        if (string.IsNullOrEmpty(icon)) return;
        float s = size * 0.5f;
        using (Pen p = new Pen(color, strokeWidth))
        using (SolidBrush b = new SolidBrush(color)) {
            p.StartCap = LineCap.Round;
            p.EndCap = LineCap.Round;
            p.LineJoin = LineJoin.Round;

            if (icon == "library") {
                // Sleek stacked library / layers cards icon
                g.DrawLine(p, cx - s * 0.58f, cy - s * 0.78f, cx + s * 0.58f, cy - s * 0.78f);
                g.DrawLine(p, cx - s * 0.78f, cy - s * 0.40f, cx + s * 0.78f, cy - s * 0.40f);
                RectangleF front = new RectangleF(cx - s * 0.92f, cy - s * 0.02f, s * 1.84f, s * 0.92f);
                using (GraphicsPath r2 = RoundRectF(front, s * 0.30f)) {
                    if (filled) g.FillPath(b, r2);
                    else g.DrawPath(p, r2);
                }
                if (filled) {
                    using (Pen cut = new Pen(Color.FromArgb(180, 18, 16, 30), 1.3f)) {
                        cut.StartCap = LineCap.Round;
                        cut.EndCap = LineCap.Round;
                        g.DrawLine(cut, cx - s * 0.36f, cy + s * 0.44f, cx + s * 0.36f, cy + s * 0.44f);
                    }
                }
            } else if (icon == "music") {
                // Modern beamed eighth-notes
                float nx1 = cx - s * 0.48f;
                float nx2 = cx + s * 0.48f;
                float ny1 = cy + s * 0.48f;
                float ny2 = cy + s * 0.34f;
                g.DrawLine(p, nx1 + s * 0.22f, ny1 - s * 0.05f, nx1 + s * 0.22f, cy - s * 0.62f);
                g.DrawLine(p, nx2 + s * 0.22f, ny2 - s * 0.05f, nx2 + s * 0.22f, cy - s * 0.78f);
                g.DrawLine(p, nx1 + s * 0.22f, cy - s * 0.62f, nx2 + s * 0.22f, cy - s * 0.78f);
                RectangleF head1 = new RectangleF(nx1 - s * 0.28f, ny1 - s * 0.24f, s * 0.54f, s * 0.44f);
                RectangleF head2 = new RectangleF(nx2 - s * 0.28f, ny2 - s * 0.24f, s * 0.54f, s * 0.44f);
                if (filled) {
                    g.FillEllipse(b, head1);
                    g.FillEllipse(b, head2);
                } else {
                    g.DrawEllipse(p, head1);
                    g.DrawEllipse(p, head2);
                }
            } else if (icon == "video") {
                // Modern rounded film / play-screen icon
                RectangleF frame = new RectangleF(cx - s * 0.92f, cy - s * 0.70f, s * 1.84f, s * 1.40f);
                using (GraphicsPath rp = RoundRectF(frame, s * 0.38f)) {
                    g.DrawPath(p, rp);
                }
                PointF[] tri = new PointF[] {
                    new PointF(cx - s * 0.22f, cy - s * 0.34f),
                    new PointF(cx - s * 0.22f, cy + s * 0.34f),
                    new PointF(cx + s * 0.38f, cy)
                };
                if (filled) g.FillPolygon(b, tri);
                else g.DrawPolygon(p, tri);
            } else if (icon == "heart") {
                using (GraphicsPath hp = CreateHeartPath(cx, cy + s * 0.02f, s * 0.90f)) {
                    if (filled) g.FillPath(b, hp);
                    else g.DrawPath(p, hp);
                }
            } else if (icon == "heart_outline") {
                using (GraphicsPath hp = CreateHeartPath(cx, cy + s * 0.02f, s * 0.90f)) {
                    g.DrawPath(p, hp);
                }
            } else if (icon == "search") {
                float rad = s * 0.62f;
                g.DrawEllipse(p, cx - s * 0.78f, cy - s * 0.78f, rad * 2f, rad * 2f);
                g.DrawLine(p, cx + s * 0.28f, cy + s * 0.28f, cx + s * 0.84f, cy + s * 0.84f);
            } else if (icon == "folder") {
                // Sleek rounded folder with tab
                GraphicsPath fp = new GraphicsPath();
                float l = cx - s * 0.92f, r = cx + s * 0.92f, t = cy - s * 0.72f, bt = cy + s * 0.74f;
                fp.AddArc(l, t, s * 0.42f, s * 0.42f, 180, 90);
                fp.AddLine(l + s * 0.21f, t, cx - s * 0.22f, t);
                fp.AddLine(cx - s * 0.22f, t, cx - s * 0.02f, t + s * 0.28f);
                fp.AddLine(cx - s * 0.02f, t + s * 0.28f, r - s * 0.21f, t + s * 0.28f);
                fp.AddArc(r - s * 0.42f, t + s * 0.28f, s * 0.42f, s * 0.42f, 270, 90);
                fp.AddArc(r - s * 0.42f, bt - s * 0.42f, s * 0.42f, s * 0.42f, 0, 90);
                fp.AddArc(l, bt - s * 0.42f, s * 0.42f, s * 0.42f, 90, 90);
                fp.CloseFigure();
                if (filled) g.FillPath(b, fp);
                g.DrawPath(p, fp);
                fp.Dispose();
            } else if (icon == "files") {
                // Modern file with folded corner + small plus
                GraphicsPath dp = new GraphicsPath();
                float l = cx - s * 0.70f, r = cx + s * 0.70f, t = cy - s * 0.88f, bt = cy + s * 0.88f;
                dp.AddLine(l + s * 0.25f, t, cx + s * 0.20f, t);
                dp.AddLine(cx + s * 0.20f, t, r, t + s * 0.50f);
                dp.AddLine(r, t + s * 0.50f, r, bt - s * 0.25f);
                dp.AddArc(r - s * 0.50f, bt - s * 0.50f, s * 0.50f, s * 0.50f, 0, 90);
                dp.AddArc(l, bt - s * 0.50f, s * 0.50f, s * 0.50f, 90, 90);
                dp.AddArc(l, t, s * 0.50f, s * 0.50f, 180, 90);
                dp.CloseFigure();
                g.DrawPath(p, dp);
                dp.Dispose();
                g.DrawLine(p, cx, cy - s * 0.04f, cx, cy + s * 0.52f);
                g.DrawLine(p, cx - s * 0.28f, cy + s * 0.24f, cx + s * 0.28f, cy + s * 0.24f);
            } else if (icon == "settings") {
                // Modern 3-slider horizontal tuning icon (clean, minimal, super comfy!)
                float y1 = cy - s * 0.56f;
                float y2 = cy;
                float y3 = cy + s * 0.56f;
                g.DrawLine(p, cx - s * 0.84f, y1, cx + s * 0.84f, y1);
                g.DrawLine(p, cx - s * 0.84f, y2, cx + s * 0.84f, y2);
                g.DrawLine(p, cx - s * 0.84f, y3, cx + s * 0.84f, y3);
                float kr = s * 0.24f;
                using (SolidBrush bg = new SolidBrush(Color.FromArgb(245, 22, 20, 38))) {
                    g.FillEllipse(bg, cx - s * 0.36f - kr, y1 - kr, kr * 2f, kr * 2f);
                    g.FillEllipse(bg, cx + s * 0.34f - kr, y2 - kr, kr * 2f, kr * 2f);
                    g.FillEllipse(bg, cx - s * 0.14f - kr, y3 - kr, kr * 2f, kr * 2f);
                }
                g.DrawEllipse(p, cx - s * 0.36f - kr, y1 - kr, kr * 2f, kr * 2f);
                g.DrawEllipse(p, cx + s * 0.34f - kr, y2 - kr, kr * 2f, kr * 2f);
                g.DrawEllipse(p, cx - s * 0.14f - kr, y3 - kr, kr * 2f, kr * 2f);
            } else if (icon == "play") {
                GraphicsPath tp = new GraphicsPath();
                tp.AddPolygon(new PointF[] {
                    new PointF(cx - s * 0.42f, cy - s * 0.68f),
                    new PointF(cx - s * 0.42f, cy + s * 0.68f),
                    new PointF(cx + s * 0.66f, cy)
                });
                using (Pen jp = new Pen(color, strokeWidth + 0.6f)) {
                    jp.LineJoin = LineJoin.Round;
                    g.FillPath(b, tp);
                    g.DrawPath(jp, tp);
                }
                tp.Dispose();
            } else if (icon == "pause") {
                RectangleF b1 = new RectangleF(cx - s * 0.56f, cy - s * 0.66f, s * 0.36f, s * 1.32f);
                RectangleF b2 = new RectangleF(cx + s * 0.20f, cy - s * 0.66f, s * 0.36f, s * 1.32f);
                using (GraphicsPath r1 = RoundRectF(b1, s * 0.16f))
                using (GraphicsPath r2 = RoundRectF(b2, s * 0.16f)) {
                    g.FillPath(b, r1);
                    g.FillPath(b, r2);
                }
            } else if (icon == "prev") {
                RectangleF bar = new RectangleF(cx - s * 0.72f, cy - s * 0.60f, s * 0.22f, s * 1.20f);
                using (GraphicsPath rb = RoundRectF(bar, s * 0.10f)) {
                    g.FillPath(b, rb);
                }
                GraphicsPath tp = new GraphicsPath();
                tp.AddPolygon(new PointF[] {
                    new PointF(cx + s * 0.64f, cy - s * 0.56f),
                    new PointF(cx + s * 0.64f, cy + s * 0.56f),
                    new PointF(cx - s * 0.30f, cy)
                });
                using (Pen jp = new Pen(color, 1.4f)) {
                    jp.LineJoin = LineJoin.Round;
                    g.FillPath(b, tp);
                    g.DrawPath(jp, tp);
                }
                tp.Dispose();
            } else if (icon == "next") {
                GraphicsPath tp = new GraphicsPath();
                tp.AddPolygon(new PointF[] {
                    new PointF(cx - s * 0.64f, cy - s * 0.56f),
                    new PointF(cx - s * 0.64f, cy + s * 0.56f),
                    new PointF(cx + s * 0.30f, cy)
                });
                using (Pen jp = new Pen(color, 1.4f)) {
                    jp.LineJoin = LineJoin.Round;
                    g.FillPath(b, tp);
                    g.DrawPath(jp, tp);
                }
                tp.Dispose();
                RectangleF bar = new RectangleF(cx + s * 0.50f, cy - s * 0.60f, s * 0.22f, s * 1.20f);
                using (GraphicsPath rb = RoundRectF(bar, s * 0.10f)) {
                    g.FillPath(b, rb);
                }
            } else if (icon == "shuffle") {
                g.DrawLine(p, cx - s * 0.78f, cy + s * 0.48f, cx - s * 0.10f, cy + s * 0.48f);
                g.DrawLine(p, cx - s * 0.10f, cy + s * 0.48f, cx + s * 0.28f, cy - s * 0.48f);
                g.DrawLine(p, cx + s * 0.28f, cy - s * 0.48f, cx + s * 0.78f, cy - s * 0.48f);
                g.DrawLine(p, cx + s * 0.50f, cy - s * 0.76f, cx + s * 0.78f, cy - s * 0.48f);
                g.DrawLine(p, cx + s * 0.50f, cy - s * 0.20f, cx + s * 0.78f, cy - s * 0.48f);

                g.DrawLine(p, cx - s * 0.78f, cy - s * 0.48f, cx - s * 0.26f, cy - s * 0.48f);
                g.DrawLine(p, cx + s * 0.24f, cy + s * 0.48f, cx + s * 0.78f, cy + s * 0.48f);
                g.DrawLine(p, cx - s * 0.26f, cy - s * 0.48f, cx + s * 0.24f, cy + s * 0.48f);
                g.DrawLine(p, cx + s * 0.50f, cy + s * 0.20f, cx + s * 0.78f, cy + s * 0.48f);
                g.DrawLine(p, cx + s * 0.50f, cy + s * 0.76f, cx + s * 0.78f, cy + s * 0.48f);
            } else if (icon == "loop") {
                RectangleF topArc = new RectangleF(cx - s * 0.78f, cy - s * 0.54f, s * 1.56f, s * 1.08f);
                using (GraphicsPath rp = RoundRectF(topArc, s * 0.34f)) {
                    g.DrawPath(p, rp);
                }
                g.DrawLine(p, cx + s * 0.16f, cy - s * 0.80f, cx + s * 0.44f, cy - s * 0.54f);
                g.DrawLine(p, cx + s * 0.16f, cy - s * 0.28f, cx + s * 0.44f, cy - s * 0.54f);
            } else if (icon == "speed") {
                // Sleek gauge / speedometer icon
                g.DrawArc(p, cx - s * 0.82f, cy - s * 0.66f, s * 1.64f, s * 1.64f, 195, 150);
                g.DrawLine(p, cx, cy + s * 0.24f, cx + s * 0.46f, cy - s * 0.34f);
                g.FillEllipse(b, cx - s * 0.18f, cy + s * 0.08f, s * 0.36f, s * 0.36f);
            } else if (icon == "chevron_up") {
                g.DrawLine(p, cx - s * 0.50f, cy + s * 0.22f, cx, cy - s * 0.26f);
                g.DrawLine(p, cx, cy - s * 0.26f, cx + s * 0.50f, cy + s * 0.22f);
            } else if (icon == "volume_high" || icon == "volume_low" || icon == "volume_mute") {
                GraphicsPath sp = new GraphicsPath();
                sp.AddPolygon(new PointF[] {
                    new PointF(cx - s * 0.78f, cy - s * 0.28f),
                    new PointF(cx - s * 0.38f, cy - s * 0.28f),
                    new PointF(cx + s * 0.08f, cy - s * 0.66f),
                    new PointF(cx + s * 0.08f, cy + s * 0.66f),
                    new PointF(cx - s * 0.38f, cy + s * 0.28f),
                    new PointF(cx - s * 0.78f, cy + s * 0.28f)
                });
                g.DrawPath(p, sp);
                if (filled && icon != "volume_mute") g.FillPath(b, sp);
                sp.Dispose();
                if (icon == "volume_low" || icon == "volume_high") {
                    g.DrawArc(p, cx + s * 0.04f, cy - s * 0.34f, s * 0.44f, s * 0.68f, -55, 110);
                }
                if (icon == "volume_high") {
                    g.DrawArc(p, cx + s * 0.12f, cy - s * 0.64f, s * 0.74f, s * 1.28f, -55, 110);
                }
                if (icon == "volume_mute") {
                    g.DrawLine(p, cx + s * 0.34f, cy - s * 0.30f, cx + s * 0.86f, cy + s * 0.30f);
                    g.DrawLine(p, cx + s * 0.86f, cy - s * 0.30f, cx + s * 0.34f, cy + s * 0.30f);
                }
            } else if (icon == "close") {
                g.DrawLine(p, cx - s * 0.56f, cy - s * 0.56f, cx + s * 0.56f, cy + s * 0.56f);
                g.DrawLine(p, cx + s * 0.56f, cy - s * 0.56f, cx - s * 0.56f, cy + s * 0.56f);
            } else if (icon == "min") {
                g.DrawLine(p, cx - s * 0.58f, cy, cx + s * 0.58f, cy);
            } else if (icon == "max") {
                RectangleF sq = new RectangleF(cx - s * 0.56f, cy - s * 0.56f, s * 1.12f, s * 1.12f);
                using (GraphicsPath rp = RoundRectF(sq, s * 0.24f)) {
                    g.DrawPath(p, rp);
                }
            } else if (icon == "restore") {
                RectangleF sq2 = new RectangleF(cx - s * 0.28f, cy - s * 0.62f, s * 0.88f, s * 0.88f);
                using (GraphicsPath rp2 = RoundRectF(sq2, s * 0.20f)) {
                    g.DrawPath(p, rp2);
                }
                RectangleF sq1 = new RectangleF(cx - s * 0.60f, cy - s * 0.28f, s * 0.88f, s * 0.88f);
                using (GraphicsPath rp1 = RoundRectF(sq1, s * 0.20f)) {
                    using (SolidBrush back = new SolidBrush(Color.FromArgb(200, 22, 20, 38))) g.FillPath(back, rp1);
                    g.DrawPath(p, rp1);
                }
            } else if (icon == "fullscreen") {
                float d = s * 0.72f, l = s * 0.34f;
                g.DrawLine(p, cx - d, cy - d + l, cx - d, cy - d); g.DrawLine(p, cx - d, cy - d, cx - d + l, cy - d);
                g.DrawLine(p, cx + d - l, cy - d, cx + d, cy - d); g.DrawLine(p, cx + d, cy - d, cx + d, cy - d + l);
                g.DrawLine(p, cx - d, cy + d - l, cx - d, cy + d); g.DrawLine(p, cx - d, cy + d, cx - d + l, cy + d);
                g.DrawLine(p, cx + d - l, cy + d, cx + d, cy + d); g.DrawLine(p, cx + d, cy + d, cx + d, cy + d - l);
            } else if (icon == "vinyl") {
                g.DrawEllipse(p, cx - s * 0.82f, cy - s * 0.82f, s * 1.64f, s * 1.64f);
                g.DrawEllipse(p, cx - s * 0.26f, cy - s * 0.26f, s * 0.52f, s * 0.52f);
            } else if (icon == "brand") {
                // Soft modern equalizer wave bars inside the logo orb
                float bw = s * 0.24f;
                float[] hs = new float[] { s * 0.65f, s * 1.26f, s * 0.90f };
                float[] xs = new float[] { cx - s * 0.48f, cx, cx + s * 0.48f };
                for (int i = 0; i < 3; i++) {
                    RectangleF bar = new RectangleF(xs[i] - bw * 0.5f, cy - hs[i] * 0.5f, bw, hs[i]);
                    using (GraphicsPath rb = RoundRectF(bar, bw * 0.5f)) {
                        g.FillPath(b, rb);
                    }
                }
            }
        }
    }

    public static Icon CreateAppIcon(Color accent, Color secondary) {
        using (Bitmap bmp = new Bitmap(64, 64))
        using (Graphics g = Graphics.FromImage(bmp)) {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.Clear(Color.Transparent);
            Rectangle r = new Rectangle(3, 3, 58, 58);
            using (LinearGradientBrush bg = new LinearGradientBrush(r, accent, secondary, LinearGradientMode.ForwardDiagonal)) {
                FillRoundRect(g, bg, r, 16);
            }
            using (LinearGradientBrush shine = new LinearGradientBrush(new Rectangle(4, 4, 56, 28),
                Color.FromArgb(90, 255, 255, 255), Color.FromArgb(0, 255, 255, 255), LinearGradientMode.Vertical)) {
                FillRoundRect(g, shine, new Rectangle(4, 4, 56, 28), 14);
            }
            using (Pen rim = new Pen(Color.FromArgb(140, 255, 255, 255), 1.5f)) {
                DrawRoundRect(g, rim, r, 16);
            }
            DrawIcon(g, "brand", 32f, 32f, 34f, Color.White, true, 2f);
            IntPtr hIcon = bmp.GetHicon();
            Icon ico = (Icon)Icon.FromHandle(hIcon).Clone();
            DestroyIcon(hIcon);
            return ico;
        }
    }

    [DllImport("user32.dll", CharSet = CharSet.Auto)]
    private static extern bool DestroyIcon(IntPtr handle);
}

public class GlassCard : Panel {
    public int CornerRadius { get; set; }
    public Color FillColor { get; set; }
    public Color BorderColor { get; set; }
    public int RimTopAlpha { get; set; }
    public int SheenAlpha { get; set; }
    public bool DrawBottomHighlight { get; set; }

    public GlassCard() {
        this.SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
        this.BackColor = Color.Transparent;
        CornerRadius = 22;
        FillColor = Color.FromArgb(148, 22, 20, 38);
        BorderColor = Color.FromArgb(46, 255, 255, 255);
        RimTopAlpha = 74;
        SheenAlpha = 26;
        DrawBottomHighlight = false;
    }

    protected override void OnPaint(PaintEventArgs e) {
        if (Width < 4 || Height < 4) return;
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        Rectangle rect = new Rectangle(0, 0, Width - 1, Height - 1);
        int topA = GfxHelper.Clamp(FillColor.A + 16, 0, 255);
        int botA = GfxHelper.Clamp(FillColor.A - 18, 0, 255);
        // Frosted dark translucent glass letting the aurora glow flow through
        using (LinearGradientBrush bgGrad = new LinearGradientBrush(rect,
            Color.FromArgb(topA, GfxHelper.Clamp(FillColor.R + 18, 0, 255), GfxHelper.Clamp(FillColor.G + 16, 0, 255), GfxHelper.Clamp(FillColor.B + 28, 0, 255)),
            Color.FromArgb(botA, FillColor.R, FillColor.G, FillColor.B),
            LinearGradientMode.Vertical)) {
            GfxHelper.FillRoundRect(g, bgGrad, rect, CornerRadius);
        }
        // Soft top specular glass sheen
        int shineH = Math.Min(rect.Height - 2, Math.Max(14, rect.Height / 4));
        if (rect.Width > 4 && shineH > 4 && SheenAlpha > 0) {
            Rectangle shineRect = new Rectangle(rect.X + 1, rect.Y + 1, rect.Width - 2, shineH);
            using (LinearGradientBrush shine = new LinearGradientBrush(shineRect,
                Color.FromArgb(GfxHelper.Clamp(SheenAlpha, 0, 255), 255, 255, 255), Color.FromArgb(0, 255, 255, 255), LinearGradientMode.Vertical)) {
                GfxHelper.FillRoundRect(g, shine, shineRect, Math.Max(4, CornerRadius - 1));
            }
        }
        // Subtle inner luminous edge rim
        Color rimBot = Color.FromArgb(GfxHelper.Clamp(BorderColor.A, 15, 255), BorderColor.R, BorderColor.G, BorderColor.B);
        using (LinearGradientBrush rimGrad = new LinearGradientBrush(rect,
            Color.FromArgb(GfxHelper.Clamp(RimTopAlpha, 0, 255), 255, 255, 255), rimBot,
            LinearGradientMode.Vertical))
        using (Pen p = new Pen(rimGrad, 1.05f)) {
            GfxHelper.DrawRoundRect(g, p, rect, CornerRadius);
        }
        if (DrawBottomHighlight) {
            using (LinearGradientBrush hb = new LinearGradientBrush(new Rectangle(0, Height - 2, Width, 2),
                Color.FromArgb(0, 255, 255, 255), Color.FromArgb(55, 255, 255, 255), LinearGradientMode.Horizontal)) {
                ColorBlend cb = new ColorBlend(3);
                cb.Colors = new Color[] { Color.FromArgb(0, 255, 255, 255), Color.FromArgb(65, 255, 255, 255), Color.FromArgb(0, 255, 255, 255) };
                cb.Positions = new float[] { 0f, 0.5f, 1f };
                hb.InterpolationColors = cb;
                using (Pen hp = new Pen(hb, 1f)) g.DrawLine(hp, 12, Height - 1, Width - 12, Height - 1);
            }
        }
    }
}

public class AlbumArtBadge : Control {
    public Color AccentColor { get; set; }
    public Color SecondaryColor { get; set; }
    public bool IsPlaying { get; set; }

    public AlbumArtBadge() {
        this.SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.SupportsTransparentBackColor, true);
        this.BackColor = Color.Transparent;
        AccentColor = Color.FromArgb(180, 138, 253);
        SecondaryColor = Color.FromArgb(244, 114, 182);
    }

    protected override void OnPaint(PaintEventArgs e) {
        if (Width < 10 || Height < 10) return;
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        Rectangle r = new Rectangle(0, 0, Width - 1, Height - 1);

        using (LinearGradientBrush bg = new LinearGradientBrush(r,
            Color.FromArgb(215, AccentColor),
            Color.FromArgb(175, GfxHelper.Mix(AccentColor, SecondaryColor, 0.55f)),
            LinearGradientMode.ForwardDiagonal)) {
            GfxHelper.FillRoundRect(g, bg, r, 22);
        }

        // Soft glowing inner orb
        using (GraphicsPath gp = new GraphicsPath()) {
            gp.AddEllipse(-Width * 0.2f, -Height * 0.2f, Width * 0.9f, Height * 0.9f);
            using (PathGradientBrush pgb = new PathGradientBrush(gp)) {
                pgb.CenterColor = Color.FromArgb(85, 255, 255, 255);
                pgb.SurroundColors = new Color[] { Color.Transparent };
                g.FillPath(pgb, gp);
            }
        }

        // Frosted diagonal glass highlight
        Rectangle shine = new Rectangle(2, 2, Width - 4, Height / 2);
        using (LinearGradientBrush sb = new LinearGradientBrush(shine,
            Color.FromArgb(52, 255, 255, 255), Color.FromArgb(0, 255, 255, 255), LinearGradientMode.Vertical)) {
            GfxHelper.FillRoundRect(g, sb, shine, 20);
        }

        using (Pen rim = new Pen(Color.FromArgb(115, 255, 255, 255), 1.15f)) {
            GfxHelper.DrawRoundRect(g, rim, r, 22);
        }

        string icon = IsPlaying ? "brand" : "music";
        GfxHelper.DrawIcon(g, icon, Width * 0.5f, Height * 0.5f, Math.Min(Width, Height) * 0.44f, Color.FromArgb(245, 255, 255, 255), true, 2.2f);
    }
}

public class PillButton : Control {
    public int CornerRadius { get; set; }
    public Color NormalBg { get; set; }
    public Color HoverBg { get; set; }
    public Color TextColor { get; set; }
    public bool IsActive { get; set; }
    public Color ActiveBg { get; set; }
    public Color ActiveText { get; set; }
    public Color ActiveRim { get; set; }
    public Color RimColor { get; set; }
    public string IconType { get; set; }
    public bool FillIconWhenActive { get; set; }
    public bool IsGradientFill { get; set; }
    public Color GradEndColor { get; set; }
    public int BadgeCount { get; set; }
    public bool ShowBadge { get; set; }
    public bool ShowActiveDot { get; set; }
    public string RightChevronIcon { get; set; }
    public float IconSize { get; set; }
    public bool HorizontalLeft { get; set; }
    private bool hovered = false;
    private bool pressed = false;

    public PillButton() {
        this.SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.SupportsTransparentBackColor, true);
        this.BackColor = Color.Transparent;
        CornerRadius = 17;
        NormalBg = Color.FromArgb(85, 42, 40, 68);
        HoverBg = Color.FromArgb(145, 64, 60, 102);
        TextColor = Color.FromArgb(228, 226, 242);
        ActiveBg = Color.FromArgb(95, 180, 138, 253);
        ActiveText = Color.FromArgb(250, 248, 255);
        ActiveRim = Color.FromArgb(165, 200, 170, 255);
        RimColor = Color.FromArgb(46, 255, 255, 255);
        IconType = "";
        RightChevronIcon = "";
        FillIconWhenActive = false;
        IsGradientFill = false;
        GradEndColor = Color.FromArgb(236, 72, 153);
        BadgeCount = -1;
        ShowBadge = false;
        ShowActiveDot = false;
        IconSize = 16f;
        HorizontalLeft = false;
        this.Cursor = Cursors.Hand;
        this.Font = new Font("Segoe UI Semibold", 9f);
    }

    protected override void OnMouseEnter(EventArgs e) { hovered = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { hovered = false; pressed = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnMouseDown(MouseEventArgs e) { if (e.Button == MouseButtons.Left) { pressed = true; Invalidate(); } base.OnMouseDown(e); }
    protected override void OnMouseUp(MouseEventArgs e) { pressed = false; Invalidate(); base.OnMouseUp(e); }

    protected override void OnPaint(PaintEventArgs e) {
        if (Width < 4 || Height < 4) return;
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.TextRenderingHint = TextRenderingHint.ClearTypeGridFit;
        Rectangle r = new Rectangle(0, 0, Width - 1, Height - 1);
        Color bg = IsActive ? ActiveBg : (hovered ? HoverBg : NormalBg);
        Color fg = IsActive ? ActiveText : TextColor;
        if (pressed) bg = GfxHelper.Shift(bg, -14, -14, -14, Math.Min(255, bg.A + 25));

        if (IsGradientFill) {
            Color c1 = hovered ? GfxHelper.Shift(NormalBg, 18, 18, 22, NormalBg.A) : NormalBg;
            Color c2 = hovered ? GfxHelper.Shift(GradEndColor, 18, 18, 22, GradEndColor.A) : GradEndColor;
            using (LinearGradientBrush gb = new LinearGradientBrush(r, c1, c2, LinearGradientMode.ForwardDiagonal)) {
                GfxHelper.FillRoundRect(g, gb, r, CornerRadius);
            }
        } else if (bg.A > 0) {
            using (SolidBrush br = new SolidBrush(bg)) GfxHelper.FillRoundRect(g, br, r, CornerRadius);
        }

        // Top glass sheen only when button has visible surface
        if (bg.A > 20 || IsGradientFill) {
            int sheenH = Math.Min(r.Height - 2, Math.Max(4, r.Height / 2));
            Rectangle sheenRect = new Rectangle(r.X + 1, r.Y + 1, r.Width - 2, sheenH);
            using (LinearGradientBrush sheen = new LinearGradientBrush(sheenRect,
                Color.FromArgb(IsActive || IsGradientFill ? 44 : 24, 255, 255, 255),
                Color.FromArgb(0, 255, 255, 255), LinearGradientMode.Vertical)) {
                GfxHelper.FillRoundRect(g, sheen, sheenRect, CornerRadius);
            }
            Color rimC = IsActive ? ActiveRim : (hovered ? GfxHelper.Shift(RimColor, 0, 0, 0, Math.Min(255, RimColor.A + 45)) : RimColor);
            using (Pen rim = new Pen(rimC, 1f)) {
                GfxHelper.DrawRoundRect(g, rim, r, CornerRadius);
            }
        }

        bool hasIcon = !string.IsNullOrEmpty(IconType);
        bool hasText = !string.IsNullOrEmpty(this.Text);

        if (hasIcon && !hasText) {
            GfxHelper.DrawIcon(g, IconType, Width * 0.5f, Height * 0.5f - (ShowActiveDot && IsActive ? 1.5f : 0f), IconSize, fg, FillIconWhenActive && IsActive, 1.75f);
            if (ShowActiveDot && IsActive) {
                using (SolidBrush dot = new SolidBrush(ActiveRim)) {
                    g.FillEllipse(dot, Width * 0.5f - 2f, Height - 6.5f, 4f, 4f);
                }
            }
        } else if (hasIcon && hasText) {
            float curX = HorizontalLeft ? 10f : 12f;
            float cy = Height * 0.5f;
            GfxHelper.DrawIcon(g, IconType, curX + 7f, cy, IconSize, IsActive ? fg : GfxHelper.Shift(fg, -10, -10, -5, 235), FillIconWhenActive && IsActive, 1.65f);
            int rightReserve = 10;
            if (!string.IsNullOrEmpty(RightChevronIcon)) {
                GfxHelper.DrawIcon(g, RightChevronIcon, Width - 14f, cy, 10f, GfxHelper.Shift(fg, -20, -20, -10, 210), false, 1.7f);
                rightReserve = 24;
            }
            if (ShowBadge && BadgeCount >= 0) {
                string btxt = BadgeCount.ToString();
                Size bsz = TextRenderer.MeasureText(btxt, this.Font);
                int bw = Math.Max(20, bsz.Width - 2);
                int bh = 18;
                Rectangle br = new Rectangle(Width - bw - 8, (Height - bh) / 2, bw, bh);
                using (SolidBrush bb = new SolidBrush(IsActive ? Color.FromArgb(65, 255, 255, 255) : Color.FromArgb(42, 255, 255, 255))) {
                    GfxHelper.FillRoundRect(g, bb, br, 9);
                }
                using (Font bf = new Font("Segoe UI Semibold", 7.5f)) {
                    TextRenderer.DrawText(g, btxt, bf, br, IsActive ? Color.White : Color.FromArgb(200, 198, 222), TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);
                }
                rightReserve = bw + 13;
            }
            Rectangle tr = new Rectangle((int)(curX + 20), 0, Math.Max(10, Width - (int)(curX + 20) - rightReserve), Height);
            TextRenderer.DrawText(g, this.Text, this.Font, tr, fg, TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPrefix);
        } else {
            TextRenderer.DrawText(g, this.Text, this.Font, r, fg, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPrefix);
        }
    }
}

public class NeonSlider : Control {
    public double Maximum { get; set; }
    private double _val = 0;
    public double Value {
        get { return _val; }
        set { _val = Math.Max(0, Math.Min(Maximum, value)); Invalidate(); }
    }
    public Color AccentColor { get; set; }
    public Color SecondaryColor { get; set; }
    public event EventHandler ValueScrolled;
    private bool hovered = false;
    private bool dragging = false;

    public NeonSlider() {
        this.SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.SupportsTransparentBackColor, true);
        this.BackColor = Color.Transparent;
        this.Height = 20;
        this.Cursor = Cursors.Hand;
        Maximum = 100;
        AccentColor = Color.FromArgb(180, 138, 253);
        SecondaryColor = Color.FromArgb(244, 114, 182);
    }

    protected override void OnMouseEnter(EventArgs e) { hovered = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { hovered = false; Invalidate(); base.OnMouseLeave(e); }

    protected override void OnPaint(PaintEventArgs e) {
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        int cy = Height / 2;
        int pad = 8;
        int trackW = Width - pad * 2;
        if (trackW <= 0) return;

        using (Pen bgPen = new Pen(Color.FromArgb(48, 255, 255, 255), 5)) {
            bgPen.StartCap = LineCap.Round;
            bgPen.EndCap = LineCap.Round;
            g.DrawLine(bgPen, pad, cy, pad + trackW, cy);
        }

        double pct = Maximum > 0 ? (_val / Maximum) : 0;
        int fillW = (int)(trackW * pct);
        if (fillW > 1) {
            Rectangle gr = new Rectangle(pad, cy - 3, Math.Max(2, fillW), 6);
            using (LinearGradientBrush lg = new LinearGradientBrush(gr, AccentColor, GfxHelper.Mix(AccentColor, SecondaryColor, 0.45f), LinearGradientMode.Horizontal))
            using (Pen fgPen = new Pen(lg, 5)) {
                fgPen.StartCap = LineCap.Round;
                fgPen.EndCap = LineCap.Round;
                g.DrawLine(fgPen, pad, cy, pad + fillW, cy);
            }
        }

        int kx = pad + fillW;
        int haloR = (hovered || dragging) ? 9 : 7;
        int knobR = (hovered || dragging) ? 6 : 5;
        using (SolidBrush glow = new SolidBrush(Color.FromArgb((hovered || dragging) ? 95 : 55, AccentColor))) {
            g.FillEllipse(glow, kx - haloR, cy - haloR, haloR * 2, haloR * 2);
        }
        using (SolidBrush br = new SolidBrush(Color.FromArgb(248, 245, 255))) {
            g.FillEllipse(br, kx - knobR, cy - knobR, knobR * 2, knobR * 2);
        }
    }

    private void UpdateFromMouse(int x) {
        int pad = 8;
        int trackW = Width - pad * 2;
        if (trackW <= 0) return;
        double pct = Math.Max(0.0, Math.Min(1.0, (double)(x - pad) / trackW));
        Value = pct * Maximum;
        if (ValueScrolled != null) ValueScrolled(this, EventArgs.Empty);
    }

    protected override void OnMouseDown(MouseEventArgs e) {
        if (e.Button == MouseButtons.Left) { dragging = true; UpdateFromMouse(e.X); }
        base.OnMouseDown(e);
    }
    protected override void OnMouseMove(MouseEventArgs e) {
        if (e.Button == MouseButtons.Left && dragging) UpdateFromMouse(e.X);
        base.OnMouseMove(e);
    }
    protected override void OnMouseUp(MouseEventArgs e) { dragging = false; Invalidate(); base.OnMouseUp(e); }
}

public class SmoothSongList : Control {
    public List<TrackItem> Items = new List<TrackItem>();
    public TrackItem ActiveTrack = null;
    public Color AccentColor = Color.FromArgb(180, 138, 253);
    public Color SecondaryColor = Color.FromArgb(244, 114, 182);
    public event Action<TrackItem> TrackDoubleClicked;
    public event Action<TrackItem> FavoriteToggled;
    public event Action EmptyOpenRequested;

    private int hoverIndex = -1;
    private bool hoverEmptyBtn = false;
    private int scrollOffset = 0;
    private int rowHeight = 48;
    private int headerHeight = 36;
    private Rectangle emptyBtnRect = Rectangle.Empty;

    private Font headFont;
    private Font rowFont;
    private Font activeFont;
    private Font badgeFont;
    private Font emptyTitleFont;
    private Font emptySubFont;
    private Font emptyBtnFont;

    public SmoothSongList() {
        this.SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
        this.BackColor = Color.Transparent;
        this.Cursor = Cursors.Hand;
        headFont = new Font("Segoe UI Semibold", 8f);
        rowFont = new Font("Segoe UI", 9.5f);
        activeFont = new Font("Segoe UI Semibold", 9.5f);
        badgeFont = new Font("Segoe UI Semibold", 7.2f);
        emptyTitleFont = new Font("Segoe UI Semibold", 12.5f);
        emptySubFont = new Font("Segoe UI", 9.2f);
        emptyBtnFont = new Font("Segoe UI Semibold", 9f);
    }

    protected override void Dispose(bool disposing) {
        if (disposing) {
            if (headFont != null) headFont.Dispose();
            if (rowFont != null) rowFont.Dispose();
            if (activeFont != null) activeFont.Dispose();
            if (badgeFont != null) badgeFont.Dispose();
            if (emptyTitleFont != null) emptyTitleFont.Dispose();
            if (emptySubFont != null) emptySubFont.Dispose();
            if (emptyBtnFont != null) emptyBtnFont.Dispose();
        }
        base.Dispose(disposing);
    }

    public void ResetScroll() { scrollOffset = 0; hoverIndex = -1; Invalidate(); }

    protected override void OnMouseWheel(MouseEventArgs e) {
        int maxScroll = Math.Max(0, Items.Count * rowHeight - (Height - headerHeight));
        scrollOffset = Math.Max(0, Math.Min(maxScroll, scrollOffset - (e.Delta / 120) * rowHeight * 2));
        UpdateHover(PointToClient(Cursor.Position));
        Invalidate();
        base.OnMouseWheel(e);
    }

    private void UpdateHover(Point pt) {
        if (Items.Count == 0) {
            bool h = emptyBtnRect.Contains(pt);
            if (h != hoverEmptyBtn) { hoverEmptyBtn = h; Invalidate(); }
            this.Cursor = h ? Cursors.Hand : Cursors.Default;
            return;
        }
        this.Cursor = Cursors.Hand;
        if (pt.Y < headerHeight) {
            if (hoverIndex != -1) { hoverIndex = -1; Invalidate(); }
            return;
        }
        int idx = (pt.Y - headerHeight + scrollOffset) / rowHeight;
        if (idx < 0 || idx >= Items.Count) idx = -1;
        if (idx != hoverIndex) { hoverIndex = idx; Invalidate(); }
    }

    protected override void OnMouseMove(MouseEventArgs e) { UpdateHover(e.Location); base.OnMouseMove(e); }
    protected override void OnMouseLeave(EventArgs e) { hoverIndex = -1; hoverEmptyBtn = false; Invalidate(); base.OnMouseLeave(e); }

    protected override void OnMouseClick(MouseEventArgs e) {
        if (Items.Count == 0) {
            if (emptyBtnRect.Contains(e.Location) && EmptyOpenRequested != null) {
                EmptyOpenRequested();
            }
            return;
        }
        if (e.Y < headerHeight) return;
        int idx = (e.Y - headerHeight + scrollOffset) / rowHeight;
        if (idx < 0 || idx >= Items.Count) return;
        TrackItem item = Items[idx];
        if (e.X >= Width - 70) {
            item.IsFav = !item.IsFav;
            if (FavoriteToggled != null) FavoriteToggled(item);
            Invalidate();
        }
        base.OnMouseClick(e);
    }

    protected override void OnMouseDoubleClick(MouseEventArgs e) {
        if (Items.Count == 0 || e.Y < headerHeight) return;
        int idx = (e.Y - headerHeight + scrollOffset) / rowHeight;
        if (idx >= 0 && idx < Items.Count && e.X < Width - 70) {
            if (TrackDoubleClicked != null) TrackDoubleClicked(Items[idx]);
        }
        base.OnMouseDoubleClick(e);
    }

    protected override void OnPaint(PaintEventArgs e) {
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.TextRenderingHint = TextRenderingHint.ClearTypeGridFit;

        Color colDim = Color.FromArgb(156, 152, 184);
        Color colText = Color.FromArgb(240, 238, 250);

        // Header
        TextRenderer.DrawText(g, "#", headFont, new Rectangle(18, 0, 32, headerHeight), colDim, TextFormatFlags.VerticalCenter);
        TextRenderer.DrawText(g, "TITLE", headFont, new Rectangle(56, 0, Math.Max(40, Width - 230), headerHeight), colDim, TextFormatFlags.VerticalCenter);
        TextRenderer.DrawText(g, "FORMAT", headFont, new Rectangle(Width - 165, 0, 80, headerHeight), colDim, TextFormatFlags.VerticalCenter);
        TextRenderer.DrawText(g, "FAV", headFont, new Rectangle(Width - 70, 0, 52, headerHeight), colDim, TextFormatFlags.VerticalCenter | TextFormatFlags.HorizontalCenter);

        using (Pen sep = new Pen(Color.FromArgb(30, 255, 255, 255))) {
            g.DrawLine(sep, 12, headerHeight - 1, Width - 12, headerHeight - 1);
        }

        if (Items.Count == 0) {
            int cx = Width / 2;
            int cy = headerHeight + (Height - headerHeight) / 2 - 22;

            // Soft circular frosted emblem
            Rectangle orb = new Rectangle(cx - 32, cy - 68, 64, 64);
            using (SolidBrush ob = new SolidBrush(Color.FromArgb(32, AccentColor))) {
                g.FillEllipse(ob, orb);
            }
            using (Pen op = new Pen(Color.FromArgb(72, AccentColor), 1.1f)) {
                g.DrawEllipse(op, orb);
            }
            GfxHelper.DrawIcon(g, "folder", cx, cy - 36, 28f, GfxHelper.Shift(AccentColor, 28, 26, 18, 235), false, 1.8f);

            TextRenderer.DrawText(g, "Your cozy corner is empty", emptyTitleFont,
                new Rectangle(20, cy + 8, Width - 40, 28), colText, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);
            TextRenderer.DrawText(g, "Drop music or videos anywhere here, or pick a folder to start.", emptySubFont,
                new Rectangle(30, cy + 36, Width - 60, 26), colDim, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter);

            emptyBtnRect = new Rectangle(cx - 72, cy + 74, 144, 36);
            using (LinearGradientBrush gb = new LinearGradientBrush(emptyBtnRect,
                Color.FromArgb(hoverEmptyBtn ? 195 : 140, AccentColor),
                Color.FromArgb(hoverEmptyBtn ? 165 : 110, GfxHelper.Mix(AccentColor, SecondaryColor, 0.5f)),
                LinearGradientMode.ForwardDiagonal)) {
                GfxHelper.FillRoundRect(g, gb, emptyBtnRect, 18);
            }
            using (Pen brim = new Pen(Color.FromArgb(115, 255, 255, 255), 1f)) {
                GfxHelper.DrawRoundRect(g, brim, emptyBtnRect, 18);
            }
            GfxHelper.DrawIcon(g, "folder", emptyBtnRect.X + 26, emptyBtnRect.Y + 18, 15f, Color.White, false, 1.7f);
            TextRenderer.DrawText(g, "Open Folder", emptyBtnFont,
                new Rectangle(emptyBtnRect.X + 38, emptyBtnRect.Y, emptyBtnRect.Width - 44, emptyBtnRect.Height),
                Color.White, TextFormatFlags.VerticalCenter | TextFormatFlags.Left);
            return;
        }

        emptyBtnRect = Rectangle.Empty;
        g.SetClip(new Rectangle(0, headerHeight, Width, Height - headerHeight));

        int totalH = Items.Count * rowHeight;
        int viewH = Height - headerHeight;
        int contentRightPad = (totalH > viewH) ? 14 : 6;

        int firstIdx = Math.Max(0, scrollOffset / rowHeight);
        int lastIdx = Math.Min(Items.Count - 1, (scrollOffset + Height) / rowHeight + 1);

        for (int i = firstIdx; i <= lastIdx; i++) {
            int y = headerHeight + i * rowHeight - scrollOffset;
            Rectangle rowRect = new Rectangle(6, y + 3, Width - 6 - contentRightPad, rowHeight - 6);
            TrackItem item = Items[i];
            bool isPlaying = (item == ActiveTrack);
            bool isHover = (i == hoverIndex);

            if (isPlaying) {
                using (LinearGradientBrush br = new LinearGradientBrush(rowRect,
                    Color.FromArgb(52, AccentColor), Color.FromArgb(20, SecondaryColor), LinearGradientMode.Horizontal)) {
                    GfxHelper.FillRoundRect(g, br, rowRect, 14);
                }
                using (Pen p = new Pen(Color.FromArgb(100, AccentColor), 1f)) {
                    GfxHelper.DrawRoundRect(g, p, rowRect, 14);
                }
            } else if (isHover) {
                using (SolidBrush br = new SolidBrush(Color.FromArgb(28, 255, 255, 255))) {
                    GfxHelper.FillRoundRect(g, br, rowRect, 14);
                }
                using (Pen p = new Pen(Color.FromArgb(26, 255, 255, 255), 1f)) {
                    GfxHelper.DrawRoundRect(g, p, rowRect, 14);
                }
            }

            if (isPlaying) {
                GfxHelper.DrawIcon(g, "brand", 28f, y + rowHeight * 0.5f, 16f, AccentColor, true, 1.5f);
            } else {
                TextRenderer.DrawText(g, (i + 1).ToString(), rowFont,
                    new Rectangle(18, y, 32, rowHeight), colDim, TextFormatFlags.VerticalCenter);
            }

            TextRenderer.DrawText(g, item.Name, isPlaying ? activeFont : rowFont,
                new Rectangle(56, y, Math.Max(40, Width - 230), rowHeight), isPlaying ? Color.White : colText,
                TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPrefix);

            // Soft Glass Format Pill
            Rectangle pillRect = new Rectangle(Width - 165, y + 12, 68, 24);
            using (SolidBrush pBr = new SolidBrush(Color.FromArgb(30, 255, 255, 255))) {
                GfxHelper.FillRoundRect(g, pBr, pillRect, 12);
            }
            using (SolidBrush dotBr = new SolidBrush(item.IsVideo ? Color.FromArgb(125, 211, 252) : AccentColor)) {
                g.FillEllipse(dotBr, pillRect.X + 9, pillRect.Y + 9, 6, 6);
            }
            TextRenderer.DrawText(g, item.Ext, badgeFont, new Rectangle(pillRect.X + 18, pillRect.Y, pillRect.Width - 20, pillRect.Height),
                Color.FromArgb(228, 224, 244), TextFormatFlags.VerticalCenter);

            // Vector Heart Favorite Toggle
            Color favCol = item.IsFav ? SecondaryColor : Color.FromArgb(140, 140, 170);
            GfxHelper.DrawIcon(g, item.IsFav ? "heart" : "heart_outline", Width - 44f, y + rowHeight * 0.5f, 16f, favCol, item.IsFav, 1.6f);
        }

        // Custom sleek glassy scrollbar
        if (totalH > viewH && viewH > 40) {
            int trackX = Width - 8;
            int thumbH = Math.Max(28, (int)((double)viewH * viewH / totalH));
            int maxScroll = totalH - viewH;
            int thumbY = headerHeight + (int)((double)scrollOffset / maxScroll * (viewH - thumbH));
            using (SolidBrush sb = new SolidBrush(Color.FromArgb(55, 255, 255, 255))) {
                GfxHelper.FillRoundRect(g, sb, new Rectangle(trackX, thumbY + 4, 4, thumbH - 8), 2);
            }
        }
        g.ResetClip();
    }
}

public class VinylStage : Control {
    public Color AccentColor = Color.FromArgb(180, 138, 253);
    public Color SecondaryColor = Color.FromArgb(244, 114, 182);
    public float Angle = 0f;
    public bool IsSpinning = false;
    private float armAngle = -26f;

    public VinylStage() {
        this.SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
        this.BackColor = Color.Transparent;
    }

    public void TickAnimation() {
        float targetArm = IsSpinning ? -4f : -26f;
        float diff = targetArm - armAngle;
        bool needRepaint = false;
        if (Math.Abs(diff) > 0.15f) {
            armAngle += diff * 0.14f;
            needRepaint = true;
        }
        if (IsSpinning) {
            Angle = (Angle + 1.8f) % 360f;
            needRepaint = true;
        }
        if (needRepaint) Invalidate();
    }

    protected override void OnPaint(PaintEventArgs e) {
        if (Width < 30 || Height < 30) return;
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        Rectangle r = new Rectangle(0, 0, Width - 1, Height - 1);

        // Soft recessed frosted glass stage
        using (LinearGradientBrush bg = new LinearGradientBrush(r,
            Color.FromArgb(110, 16, 15, 28), Color.FromArgb(80, 10, 10, 20), LinearGradientMode.Vertical)) {
            GfxHelper.FillRoundRect(g, bg, r, 20);
        }
        using (Pen border = new Pen(Color.FromArgb(46, 255, 255, 255), 1f)) {
            GfxHelper.DrawRoundRect(g, border, r, 20);
        }

        int cx = Width / 2 - 4;
        int cy = Height / 2;
        int rad = Math.Min(Width, Height) / 2 - 20;
        if (rad < 32) return;

        // Multi-layered soft ambient aura behind disc
        using (GraphicsPath hp = new GraphicsPath()) {
            hp.AddEllipse(cx - rad - 26, cy - rad - 26, (rad + 26) * 2, (rad + 26) * 2);
            using (PathGradientBrush pgb = new PathGradientBrush(hp)) {
                pgb.CenterColor = Color.FromArgb(IsSpinning ? 90 : 52, AccentColor);
                pgb.SurroundColors = new Color[] { Color.Transparent };
                g.FillPath(pgb, hp);
            }
        }

        // Soft drop shadow beneath disc
        using (SolidBrush sh = new SolidBrush(Color.FromArgb(95, 0, 0, 0))) {
            g.FillEllipse(sh, cx - rad + 2, cy - rad + 5, rad * 2, rad * 2);
        }

        g.TranslateTransform(cx, cy);
        g.RotateTransform(Angle);

        // Deep charcoal-obsidian vinyl disc
        using (GraphicsPath dp = new GraphicsPath()) {
            dp.AddEllipse(-rad, -rad, rad * 2, rad * 2);
            using (PathGradientBrush db = new PathGradientBrush(dp)) {
                db.CenterColor = Color.FromArgb(255, 34, 32, 48);
                db.SurroundColors = new Color[] { Color.FromArgb(255, 16, 15, 24) };
                g.FillPath(db, dp);
            }
        }

        // Delicate concentric vinyl grooves
        using (Pen gPen = new Pen(Color.FromArgb(22, 255, 255, 255), 1f)) {
            for (int off = 10; off < rad - 30; off += 7) {
                int gr = rad - off;
                g.DrawEllipse(gPen, -gr, -gr, gr * 2, gr * 2);
            }
        }

        // Subtle rotating specular sheen wedges
        using (SolidBrush sheen = new SolidBrush(Color.FromArgb(20, 255, 255, 255))) {
            g.FillPie(sheen, -rad + 3, -rad + 3, (rad - 3) * 2, (rad - 3) * 2, -48, 36);
            g.FillPie(sheen, -rad + 3, -rad + 3, (rad - 3) * 2, (rad - 3) * 2, 132, 36);
        }

        // Subtle glowing accent rim arcs
        using (Pen arcGlow = new Pen(Color.FromArgb(145, AccentColor), 2.2f)) {
            arcGlow.StartCap = LineCap.Round;
            arcGlow.EndCap = LineCap.Round;
            g.DrawArc(arcGlow, -rad + 1, -rad + 1, (rad - 1) * 2, (rad - 1) * 2, -35, 70);
            g.DrawArc(arcGlow, -rad + 1, -rad + 1, (rad - 1) * 2, (rad - 1) * 2, 145, 70);
        }

        // Rich frosted gradient inner record label
        int innerR = Math.Max(24, (int)(rad * 0.34f));
        Rectangle lr = new Rectangle(-innerR, -innerR, innerR * 2, innerR * 2);
        using (LinearGradientBrush lbg = new LinearGradientBrush(lr,
            Color.FromArgb(235, AccentColor),
            Color.FromArgb(225, GfxHelper.Mix(AccentColor, SecondaryColor, 0.65f)),
            LinearGradientMode.ForwardDiagonal)) {
            g.FillEllipse(lbg, lr);
        }
        using (Pen lrim = new Pen(Color.FromArgb(100, 255, 255, 255), 1f)) {
            g.DrawEllipse(lrim, -innerR + 4, -innerR + 4, (innerR - 4) * 2, (innerR - 4) * 2);
        }
        // Dark glass spindle hole
        using (SolidBrush ring = new SolidBrush(Color.FromArgb(110, 20, 18, 32))) {
            g.FillEllipse(ring, -8, -8, 16, 16);
        }
        using (SolidBrush hole = new SolidBrush(Color.FromArgb(255, 16, 15, 26))) {
            g.FillEllipse(hole, -5, -5, 10, 10);
        }

        g.ResetTransform();

        // Sleek minimalist tonearm on top-right
        float px = cx + rad * 0.88f;
        float py = cy - rad * 0.72f;
        g.TranslateTransform(px, py);
        g.RotateTransform(armAngle);
        using (Pen armPen = new Pen(Color.FromArgb(190, 225, 222, 240), 3.2f)) {
            armPen.StartCap = LineCap.Round;
            armPen.EndCap = LineCap.Round;
            g.DrawLine(armPen, 0, 0, -4, rad * 0.88f);
        }
        using (SolidBrush head = new SolidBrush(GfxHelper.Shift(AccentColor, 30, 25, 20, 220))) {
            GfxHelper.FillRoundRect(g, head, new Rectangle(-9, (int)(rad * 0.82f), 10, 16), 4);
        }
        g.ResetTransform();

        // Tonearm pivot base
        using (SolidBrush pivOut = new SolidBrush(Color.FromArgb(120, 40, 38, 64))) {
            g.FillEllipse(pivOut, px - 10, py - 10, 20, 20);
        }
        using (Pen pivRim = new Pen(Color.FromArgb(95, 255, 255, 255), 1.1f)) {
            g.DrawEllipse(pivRim, px - 10, py - 10, 20, 20);
        }
        using (SolidBrush pivIn = new SolidBrush(Color.FromArgb(230, 225, 222, 240))) {
            g.FillEllipse(pivIn, px - 4, py - 4, 8, 8);
        }
    }
}

public class WaveformCanvas : Control {
    public Color AccentColor = Color.FromArgb(180, 138, 253);
    public Color SecondaryColor = Color.FromArgb(244, 114, 182);
    public bool IsPlaying = false;
    private float phase = 0f;

    public WaveformCanvas() {
        this.SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
        this.BackColor = Color.Transparent;
    }

    public void TickWave() {
        phase += IsPlaying ? 0.22f : 0.03f;
        Invalidate();
    }

    protected override void OnPaint(PaintEventArgs e) {
        if (Width < 20 || Height < 16) return;
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        Rectangle r = new Rectangle(0, 0, Width - 1, Height - 1);

        using (SolidBrush bg = new SolidBrush(Color.FromArgb(100, 16, 15, 28))) {
            GfxHelper.FillRoundRect(g, bg, r, 16);
        }
        using (Pen border = new Pen(Color.FromArgb(34, 255, 255, 255), 1f)) {
            GfxHelper.DrawRoundRect(g, border, r, 16);
        }

        int bars = 34;
        float gap = 3.5f;
        float barW = (Width - 28f - (bars - 1) * gap) / bars;
        if (barW < 2f) barW = 2f;
        float midY = Height * 0.5f;

        for (int i = 0; i < bars; i++) {
            float x = 14f + i * (barW + gap);
            float dist = Math.Abs(i - (bars - 1) * 0.5f) / (bars * 0.55f);
            float env = Math.Max(0.18f, 1f - dist * dist * 0.85f);
            float h;
            if (IsPlaying) {
                float w1 = (float)Math.Abs(Math.Sin(phase + i * 0.34f));
                float w2 = (float)Math.Abs(Math.Cos(phase * 0.65f - i * 0.21f));
                h = Math.Max(6f, (0.25f + 0.75f * w1 * w2) * env * (Height - 18f));
            } else {
                // Soft comfy resting wave curve instead of flat dashes
                float idle = 0.24f + 0.16f * (float)Math.Abs(Math.Sin(phase + i * 0.42f));
                h = Math.Max(6f, idle * env * (Height - 20f));
            }
            RectangleF br = new RectangleF(x, midY - h * 0.5f, barW, h);
            float t = (float)i / Math.Max(1, bars - 1);
            Color barCol = IsPlaying
                ? GfxHelper.Mix(AccentColor, SecondaryColor, t * 0.8f)
                : Color.FromArgb(95, GfxHelper.Mix(AccentColor, Color.FromArgb(140, 145, 185), 0.55f));
            using (GraphicsPath bp = GfxHelper.RoundRectF(br, barW * 0.5f))
            using (SolidBrush brush = new SolidBrush(barCol)) {
                g.FillPath(brush, bp);
            }
        }
    }
}

    public interface IMediaEngine : IDisposable
    {
        string EngineName { get; }
        bool IsFullCodecSupport { get; }
        void Load(string filePath, bool isVideo);
        void Stop();
        void SetPaused(bool paused);
        void SetLoopOne(bool enabled);
        void SetVolume(int volume0To100);
        void SetSpeed(double speed);
        void Seek(double seconds);
        double Position { get; }
        double Duration { get; }
        bool IsEof { get; }
    }

    public sealed class MpvEngine : IMediaEngine
    {
        private const int MPV_FORMAT_FLAG = 3;
        private const int MPV_FORMAT_INT64 = 4;
        private const int MPV_FORMAT_DOUBLE = 5;

        [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
        private static extern bool SetDllDirectory(string lpPathName);

        [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
        private static extern IntPtr LoadLibrary(string lpFileName);

        [DllImport("libmpv-2.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern IntPtr mpv_create();

        [DllImport("libmpv-2.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int mpv_initialize(IntPtr ctx);

        [DllImport("libmpv-2.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern void mpv_terminate_destroy(IntPtr ctx);

        [DllImport("libmpv-2.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int mpv_set_option(IntPtr ctx, byte[] name, int format, ref long data);

        [DllImport("libmpv-2.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int mpv_set_option_string(IntPtr ctx, byte[] name, byte[] data);

        [DllImport("libmpv-2.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int mpv_command(IntPtr ctx, IntPtr[] args);

        [DllImport("libmpv-2.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int mpv_set_property_string(IntPtr ctx, byte[] name, byte[] data);

        [DllImport("libmpv-2.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int mpv_get_property(IntPtr ctx, byte[] name, int format, ref double data);

        [DllImport("libmpv-2.dll", CallingConvention = CallingConvention.Cdecl)]
        private static extern int mpv_get_property(IntPtr ctx, byte[] name, int format, ref int data);

        private IntPtr _ctx = IntPtr.Zero;
        public string DllPath { get; private set; }
        public string EngineName { get { return "libmpv (HWDEC)"; } }
        public bool IsFullCodecSupport { get { return true; } }

        private static byte[] Utf8Z(string s)
        {
            byte[] raw = Encoding.UTF8.GetBytes(s ?? "");
            byte[] buf = new byte[raw.Length + 1];
            Buffer.BlockCopy(raw, 0, buf, 0, raw.Length);
            return buf;
        }

        private static IntPtr AllocUtf8Z(string s)
        {
            byte[] buf = Utf8Z(s);
            IntPtr ptr = Marshal.AllocHGlobal(buf.Length);
            Marshal.Copy(buf, 0, ptr, buf.Length);
            return ptr;
        }

        public static string LocateDll(string customDllPath)
        {
            List<string> candidates = new List<string>();
            if (!string.IsNullOrEmpty(customDllPath)) candidates.Add(customDllPath);

            string baseDir = AppDomain.CurrentDomain.BaseDirectory;
            candidates.Add(Path.Combine(baseDir, "libmpv-2.dll"));
            candidates.Add(Path.Combine(baseDir, @"mpv\libmpv-2.dll"));

            string localRoot = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                @"AuraPlayer\mpv");
            candidates.Add(Path.Combine(localRoot, "libmpv-2.dll"));

            for (int i = 0; i < candidates.Count; i++)
            {
                if (File.Exists(candidates[i])) return candidates[i];
            }

            if (Directory.Exists(localRoot))
            {
                try
                {
                    string[] found = Directory.GetFiles(localRoot, "libmpv-2.dll", SearchOption.AllDirectories);
                    if (found.Length > 0) return found[0];
                }
                catch { }
            }
            return null;
        }

        public string Initialize(IntPtr videoHostHwnd, string customDllPath)
        {
            Dispose();
            string dll = LocateDll(customDllPath);
            if (dll == null)
                return "libmpv-2.dll not found";

            string dir = Path.GetDirectoryName(dll);
            SetDllDirectory(dir);
            IntPtr mod = LoadLibrary(dll);
            if (mod == IntPtr.Zero)
            {
                int err = Marshal.GetLastWin32Error();
                return "LoadLibrary failed (Win32 error " + err + ")";
            }

            DllPath = dll;
            try
            {
                _ctx = mpv_create();
                if (_ctx == IntPtr.Zero) return "mpv_create() returned null";

                long wid = videoHostHwnd.ToInt64();
                mpv_set_option(_ctx, Utf8Z("wid"), MPV_FORMAT_INT64, ref wid);
                mpv_set_option_string(_ctx, Utf8Z("hwdec"), Utf8Z("auto-safe"));
                mpv_set_option_string(_ctx, Utf8Z("vo"), Utf8Z("gpu"));
                mpv_set_option_string(_ctx, Utf8Z("osc"), Utf8Z("no"));
                mpv_set_option_string(_ctx, Utf8Z("osd-level"), Utf8Z("0"));
                mpv_set_option_string(_ctx, Utf8Z("input-default-bindings"), Utf8Z("no"));
                mpv_set_option_string(_ctx, Utf8Z("input-vo-keyboard"), Utf8Z("no"));
                mpv_set_option_string(_ctx, Utf8Z("keep-open"), Utf8Z("yes"));
                mpv_set_option_string(_ctx, Utf8Z("idle"), Utf8Z("yes"));
                mpv_set_option_string(_ctx, Utf8Z("cursor-autohide"), Utf8Z("1500"));

                int rc = mpv_initialize(_ctx);
                if (rc < 0)
                {
                    Dispose();
                    return "mpv_initialize() failed (code " + rc + ")";
                }
                return null;
            }
            catch (Exception ex)
            {
                Dispose();
                return ex.Message;
            }
        }

        private int RunCommand(string[] parts)
        {
            if (_ctx == IntPtr.Zero) return -1;
            IntPtr[] ptrs = new IntPtr[parts.Length + 1];
            try
            {
                for (int i = 0; i < parts.Length; i++) ptrs[i] = AllocUtf8Z(parts[i]);
                ptrs[parts.Length] = IntPtr.Zero;
                return mpv_command(_ctx, ptrs);
            }
            finally
            {
                for (int i = 0; i < parts.Length; i++)
                {
                    if (ptrs[i] != IntPtr.Zero) Marshal.FreeHGlobal(ptrs[i]);
                }
            }
        }

        public void Load(string filePath, bool isVideo)
        {
            if (_ctx == IntPtr.Zero) return;
            mpv_set_property_string(_ctx, Utf8Z("vid"), Utf8Z(isVideo ? "auto" : "no"));
            RunCommand(new string[] { "loadfile", filePath, "replace" });
            SetPaused(false);
        }

        public void Stop()
        {
            RunCommand(new string[] { "stop" });
        }

        public void SetPaused(bool paused)
        {
            if (_ctx == IntPtr.Zero) return;
            mpv_set_property_string(_ctx, Utf8Z("pause"), Utf8Z(paused ? "yes" : "no"));
        }

        public void SetLoopOne(bool enabled)
        {
            if (_ctx == IntPtr.Zero) return;
            mpv_set_property_string(_ctx, Utf8Z("loop-file"), Utf8Z(enabled ? "inf" : "no"));
        }

        public void SetVolume(int volume0To100)
        {
            if (_ctx == IntPtr.Zero) return;
            int clamped = Math.Max(0, Math.Min(100, volume0To100));
            mpv_set_property_string(_ctx, Utf8Z("volume"), Utf8Z(clamped.ToString(CultureInfo.InvariantCulture)));
        }

        public void SetSpeed(double speed)
        {
            if (_ctx == IntPtr.Zero) return;
            double clamped = Math.Max(0.25, Math.Min(4.0, speed));
            mpv_set_property_string(_ctx, Utf8Z("speed"), Utf8Z(clamped.ToString("0.00", CultureInfo.InvariantCulture)));
        }

        public void Seek(double seconds)
        {
            if (seconds < 0) seconds = 0;
            RunCommand(new string[] { "seek", seconds.ToString(CultureInfo.InvariantCulture), "absolute" });
        }

        public double Position
        {
            get
            {
                if (_ctx == IntPtr.Zero) return 0;
                double v = 0;
                return mpv_get_property(_ctx, Utf8Z("time-pos"), MPV_FORMAT_DOUBLE, ref v) >= 0 ? v : 0;
            }
        }

        public double Duration
        {
            get
            {
                if (_ctx == IntPtr.Zero) return 0;
                double v = 0;
                return mpv_get_property(_ctx, Utf8Z("duration"), MPV_FORMAT_DOUBLE, ref v) >= 0 ? v : 0;
            }
        }

        public bool IsEof
        {
            get
            {
                if (_ctx == IntPtr.Zero) return false;
                int flag = 0;
                return mpv_get_property(_ctx, Utf8Z("eof-reached"), MPV_FORMAT_FLAG, ref flag) >= 0 && flag != 0;
            }
        }

        public void Dispose()
        {
            if (_ctx != IntPtr.Zero)
            {
                try { mpv_terminate_destroy(_ctx); } catch { }
                _ctx = IntPtr.Zero;
            }
        }
    }

    public sealed class MciFallbackEngine : IMediaEngine
    {
        [DllImport("winmm.dll", CharSet = CharSet.Unicode)]
        private static extern int mciSendString(string command, StringBuilder buffer, int bufferSize, IntPtr hwndCallback);

        private readonly IntPtr _hostHwnd;
        private readonly string _alias = "auraplayer_mci";
        private bool _opened = false;
        private bool _loopOne = false;
        private int _volume = 80;
        private bool _paused = false;

        public string EngineName { get { return "MCI Fallback (limited)"; } }
        public bool IsFullCodecSupport { get { return false; } }

        public MciFallbackEngine(IntPtr hostHwnd)
        {
            _hostHwnd = hostHwnd;
        }

        private string Send(string cmd)
        {
            StringBuilder sb = new StringBuilder(256);
            mciSendString(cmd, sb, sb.Capacity, IntPtr.Zero);
            return sb.ToString();
        }

        public void Load(string filePath, bool isVideo)
        {
            Stop();
            string openCmd = isVideo
                ? "open \"" + filePath + "\" type mpegvideo alias " + _alias + " parent " + _hostHwnd.ToInt64().ToString(CultureInfo.InvariantCulture) + " style child"
                : "open \"" + filePath + "\" alias " + _alias;
            Send(openCmd);
            _opened = true;
            _paused = false;
            Send("set " + _alias + " time format milliseconds");
            SetVolume(_volume);
            Send(_loopOne ? ("play " + _alias + " repeat") : ("play " + _alias));
        }

        public void Stop()
        {
            if (_opened)
            {
                Send("stop " + _alias);
                Send("close " + _alias);
                _opened = false;
            }
        }

        public void SetPaused(bool paused)
        {
            if (!_opened) return;
            _paused = paused;
            Send((paused ? "pause " : "resume ") + _alias);
        }

        public void SetLoopOne(bool enabled)
        {
            _loopOne = enabled;
        }

        public void SetVolume(int volume0To100)
        {
            _volume = Math.Max(0, Math.Min(100, volume0To100));
            if (_opened) Send("setaudio " + _alias + " volume to " + (_volume * 10).ToString(CultureInfo.InvariantCulture));
        }

        public void SetSpeed(double speed)
        {
            if (_opened) Send("set " + _alias + " speed " + ((int)(speed * 1000)).ToString(CultureInfo.InvariantCulture));
        }

        public void Seek(double seconds)
        {
            if (!_opened) return;
            long ms = (long)Math.Max(0, seconds * 1000.0);
            Send("seek " + _alias + " to " + ms.ToString(CultureInfo.InvariantCulture));
            if (!_paused) Send(_loopOne ? ("play " + _alias + " repeat") : ("play " + _alias));
        }

        public double Position
        {
            get
            {
                if (!_opened) return 0;
                double ms;
                return double.TryParse(Send("status " + _alias + " position"), NumberStyles.Any, CultureInfo.InvariantCulture, out ms) ? ms / 1000.0 : 0;
            }
        }

        public double Duration
        {
            get
            {
                if (!_opened) return 0;
                double ms;
                return double.TryParse(Send("status " + _alias + " length"), NumberStyles.Any, CultureInfo.InvariantCulture, out ms) ? ms / 1000.0 : 0;
            }
        }

        public bool IsEof
        {
            get
            {
                if (!_opened || _paused) return false;
                string mode = Send("status " + _alias + " mode").Trim().ToLowerInvariant();
                if (mode == "stopped" && Duration > 0.2 && Position >= Duration - 0.25)
                {
                    if (_loopOne)
                    {
                        Seek(0);
                        return false;
                    }
                    return true;
                }
                return false;
            }
        }

        public void Dispose()
        {
            Stop();
        }
    }


public class AuraPlayerForm : Form {
    [DllImport("winmm.dll", CharSet = CharSet.Unicode)]
    static extern int mciSendString(string command, StringBuilder buffer, int bufferSize, IntPtr hwndCallback);

    [DllImport("dwmapi.dll")]
    static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int attrValue, int attrSize);

    [StructLayout(LayoutKind.Sequential)]
    struct MARGINS {
        public int Left;
        public int Right;
        public int Top;
        public int Bottom;
    }

    [DllImport("dwmapi.dll")]
    static extern int DwmExtendFrameIntoClientArea(IntPtr hWnd, ref MARGINS pMarInset);

    [DllImport("user32.dll")]
    static extern bool ReleaseCapture();

    [DllImport("user32.dll")]
    static extern IntPtr SendMessage(IntPtr hWnd, int msg, int wParam, int lParam);

    const int WM_NCLBUTTONDOWN = 0x00A1;
    const int HTCAPTION = 0x0002;
    const int WM_NCHITTEST = 0x0084;
    const int HTLEFT = 10, HTRIGHT = 11, HTTOP = 12, HTTOPLEFT = 13, HTTOPRIGHT = 14, HTBOTTOM = 15, HTBOTTOMLEFT = 16, HTBOTTOMRIGHT = 17;

    static string Mci(string cmd) {
        StringBuilder sb = new StringBuilder(512);
        mciSendString(cmd, sb, sb.Capacity, IntPtr.Zero);
        return sb.ToString();
    }

    MoodTheme[] themes = new MoodTheme[] {
        new MoodTheme("Dreamy", Color.FromArgb(180, 138, 253), Color.FromArgb(244, 114, 182), Color.FromArgb(125, 211, 252), Color.FromArgb(19, 16, 35), Color.FromArgb(11, 10, 21)),
        new MoodTheme("Calm", Color.FromArgb(94, 234, 212), Color.FromArgb(125, 211, 252), Color.FromArgb(167, 139, 250), Color.FromArgb(12, 22, 30), Color.FromArgb(9, 14, 21)),
        new MoodTheme("Sunset", Color.FromArgb(251, 113, 133), Color.FromArgb(253, 186, 116), Color.FromArgb(192, 132, 252), Color.FromArgb(26, 15, 26), Color.FromArgb(14, 10, 18)),
        new MoodTheme("Midnight", Color.FromArgb(122, 162, 247), Color.FromArgb(187, 154, 247), Color.FromArgb(125, 207, 255), Color.FromArgb(13, 17, 34), Color.FromArgb(9, 11, 22))
    };

    MoodTheme activeTheme;
    Color colText = Color.FromArgb(240, 238, 250);
    Color colDim = Color.FromArgb(156, 152, 184);

    IMediaEngine mediaEngine = null;
    List<TrackItem> library = new List<TrackItem>();
    List<TrackItem> filtered = new List<TrackItem>();
    string currentTab = "recent";
    TrackItem activeTrack = null;
    bool isPlaying = false;
    bool isShuffle = false;
    bool isLoop = false;
    bool isMuted = false;
    double lastVolume = 85;
    bool isVideoMode = false;
    bool isFullscreen = false;
    double speedVal = 1.0;
    double[] speedOptions = new double[] { 0.75, 1.0, 1.25, 1.5, 2.0 };
    List<PillButton> speedButtons = new List<PillButton>();
    List<PillButton> moodButtons = new List<PillButton>();

    GlassCard titleBar, navBar, leftCard, rightCard, searchPill, settingsCard, speedCard;
    AlbumArtBadge albumBadge;
    PictureBox appLogo;
    Label lblTitleBarText, lblTitleBarNow, lblMoodPill, lblHeroTitle, lblHeroSub, lblDeckBadge, lblNpTitle, lblNpSub, lblCur, lblDur, lblGlassPct;
    PillButton btnMin, btnMax, btnClose;
    PillButton tabAll, tabMusic, tabVideo, tabFav, tabRecent;
    List<string> recentPaths = new List<string>();
    List<string> savedFolders = new List<string>();
    List<string> savedFiles = new List<string>();
    string stateFilePath = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "AuraPlayer", "state.txt");
    PillButton btnSearchIcon, btnClearSearch, btnOpenFolder, btnAddFiles, btnSettings, btnPlayAll, btnDeckFav;
    PillButton btnPlay, btnPrev, btnNext, btnShuffle, btnLoop, btnFullscreen, btnBackToVinyl, btnSpeed, btnMute;
    TextBox searchBox;
    SmoothSongList songList;
    VinylStage vinylStage;
    Panel videoHost;
    WaveformCanvas waveCanvas;
    NeonSlider seekSlider, volSlider, glassSlider;
    ToolTip tips;
    System.Windows.Forms.Timer animTimer;
    Random rng = new Random();
    Icon currentAppIcon = null;

    static readonly HashSet<string> audioExts = new HashSet<string>(StringComparer.OrdinalIgnoreCase) {
        ".mp3", ".wav", ".ogg", ".opus", ".flac", ".m4a", ".aac", ".wma"
    };
    static readonly HashSet<string> videoExts = new HashSet<string>(StringComparer.OrdinalIgnoreCase) {
        ".mp4", ".mkv", ".webm", ".avi", ".mov", ".wmv", ".m4v", ".3gp",
        ".flv", ".ts", ".m2ts", ".mts", ".mpg", ".mpeg", ".vob", ".ogv", ".asf", ".divx", ".f4v"
    };

    public AuraPlayerForm() {
        activeTheme = themes[0];
        this.Text = "AuraPlayer";
        this.FormBorderStyle = FormBorderStyle.None;
        this.Size = new Size(1220, 790);
        this.MinimumSize = new Size(980, 650);
        this.StartPosition = FormStartPosition.CenterScreen;
        this.BackColor = activeTheme.BaseBot;
        this.ForeColor = colText;
        this.Font = new Font("Segoe UI", 9.5f);
        this.KeyPreview = true;
        this.AllowDrop = true;
        this.Opacity = 0.96;
        this.DoubleBuffered = true;
        this.SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);

        tips = new ToolTip { InitialDelay = 300, ReshowDelay = 120, AutoPopDelay = 4500 };

        BuildUI();
        ApplyTheme(activeTheme);
        SetupTimer();

        this.Resize += (s, e) => {
            UpdateWindowChrome();
            LayoutAll();
        };
        this.DragEnter += (s, e) => {
            if (e.Data.GetDataPresent(DataFormats.FileDrop)) e.Effect = DragDropEffects.Copy;
        };
        this.DragDrop += (s, e) => {
            string[] paths = (string[])e.Data.GetData(DataFormats.FileDrop);
            if (paths != null && paths.Length > 0) ImportPaths(paths);
        };
        this.MouseDown += (s, e) => HidePopovers();
        this.KeyDown += (s, e) => {
            if (searchBox.Focused) {
                if (e.KeyCode == Keys.Escape) { searchBox.Text = ""; searchPill.Visible = false; this.Focus(); }
                return;
            }
            if (e.KeyCode == Keys.Space) { e.SuppressKeyPress = true; TogglePlay(); }
            else if (e.KeyCode == Keys.Right) StepSeek(5);
            else if (e.KeyCode == Keys.Left) StepSeek(-5);
            else if (e.KeyCode == Keys.Escape) {
                if (settingsCard.Visible || speedCard.Visible) HidePopovers();
                else if (isFullscreen) ToggleFullscreen();
            }
        };
        this.FormClosing += (s, e) => {
            SaveAuraState();
            if (mediaEngine != null) { mediaEngine.Dispose(); mediaEngine = null; }
            else Mci("close aura");
            if (currentAppIcon != null) currentAppIcon.Dispose();
        };
        LayoutAll();
        InitMediaEngine();
        LoadAuraState();
        if (savedFolders.Count > 0 || savedFiles.Count > 0) {
            var toImport = new List<string>();
            toImport.AddRange(savedFolders);
            toImport.AddRange(savedFiles);
            ImportPaths(toImport.ToArray(), false);
        }
        UpdateCounts();
        RenderList();
    }

    protected override void OnHandleCreated(EventArgs e) {
        base.OnHandleCreated(e);
        UpdateWindowChrome();
    }

    void UpdateWindowChrome() {
        try {
            if (!this.IsHandleCreated) return;
            int dark = 1;
            DwmSetWindowAttribute(this.Handle, 20, ref dark, sizeof(int));
            // DWMWCP_ROUND = 2 (normal), DWMWCP_DONOTROUND = 1 (maximized/fullscreen)
            int corner = (this.WindowState == FormWindowState.Maximized || isFullscreen) ? 1 : 2;
            DwmSetWindowAttribute(this.Handle, 33, ref corner, sizeof(int));
            Color bc = GfxHelper.Shift(activeTheme.Accent, -40, -40, -35, 255);
            int borderColor = (bc.B << 16) | (bc.G << 8) | bc.R;
            DwmSetWindowAttribute(this.Handle, 34, ref borderColor, sizeof(int));
            if (this.WindowState != FormWindowState.Maximized && !isFullscreen) {
                MARGINS m = new MARGINS { Left = 0, Right = 0, Top = 0, Bottom = 1 };
                DwmExtendFrameIntoClientArea(this.Handle, ref m);
            }
        } catch {}
    }

    protected override void WndProc(ref Message m) {
        if (m.Msg == WM_NCHITTEST && !isFullscreen && this.WindowState == FormWindowState.Normal) {
            Point pt = this.PointToClient(new Point(m.LParam.ToInt32() & 0xFFFF, m.LParam.ToInt32() >> 16));
            int grip = 7;
            bool left = pt.X < grip;
            bool right = pt.X >= ClientSize.Width - grip;
            bool top = pt.Y < grip;
            bool bot = pt.Y >= ClientSize.Height - grip;
            if (top && left) { m.Result = (IntPtr)HTTOPLEFT; return; }
            if (top && right) { m.Result = (IntPtr)HTTOPRIGHT; return; }
            if (bot && left) { m.Result = (IntPtr)HTBOTTOMLEFT; return; }
            if (bot && right) { m.Result = (IntPtr)HTBOTTOMRIGHT; return; }
            if (left) { m.Result = (IntPtr)HTLEFT; return; }
            if (right) { m.Result = (IntPtr)HTRIGHT; return; }
            if (top) { m.Result = (IntPtr)HTTOP; return; }
            if (bot) { m.Result = (IntPtr)HTBOTTOM; return; }
        }
        base.WndProc(ref m);
    }

    void AttachDrag(Control c) {
        c.MouseDown += (s, e) => {
            if (e.Button == MouseButtons.Left && e.Clicks == 1) {
                HidePopovers();
                ReleaseCapture();
                SendMessage(this.Handle, WM_NCLBUTTONDOWN, HTCAPTION, 0);
            }
        };
        c.DoubleClick += (s, e) => ToggleMaximize();
    }

    void ToggleMaximize() {
        if (isFullscreen) return;
        this.MaximizedBounds = Screen.FromHandle(this.Handle).WorkingArea;
        if (this.WindowState == FormWindowState.Maximized) {
            this.WindowState = FormWindowState.Normal;
            btnMax.IconType = "max";
            tips.SetToolTip(btnMax, "Maximize");
        } else {
            this.WindowState = FormWindowState.Maximized;
            btnMax.IconType = "restore";
            tips.SetToolTip(btnMax, "Restore");
        }
        btnMax.Invalidate();
        UpdateWindowChrome();
    }

    void HidePopovers() {
        if (settingsCard != null && settingsCard.Visible) settingsCard.Visible = false;
        if (speedCard != null && speedCard.Visible) speedCard.Visible = false;
    }

    protected override void OnPaintBackground(PaintEventArgs e) {
        if (ClientSize.Width <= 0 || ClientSize.Height <= 0) return;
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        Rectangle full = new Rectangle(0, 0, ClientSize.Width, ClientSize.Height);
        using (LinearGradientBrush baseBg = new LinearGradientBrush(full,
            activeTheme.BaseTop, activeTheme.BaseBot, LinearGradientMode.ForwardDiagonal)) {
            g.FillRectangle(baseBg, full);
        }
        // Rich aurora glow orbs bleeding behind the glassy title bar and cards
        using (GraphicsPath gp1 = new GraphicsPath()) {
            gp1.AddEllipse(-200, -180, 780, 720);
            using (PathGradientBrush pgb1 = new PathGradientBrush(gp1)) {
                pgb1.CenterColor = Color.FromArgb(108, activeTheme.Accent);
                pgb1.SurroundColors = new Color[] { Color.Transparent };
                g.FillPath(pgb1, gp1);
            }
        }
        using (GraphicsPath gp2 = new GraphicsPath()) {
            gp2.AddEllipse(ClientSize.Width - 520, ClientSize.Height - 460, 760, 720);
            using (PathGradientBrush pgb2 = new PathGradientBrush(gp2)) {
                pgb2.CenterColor = Color.FromArgb(80, activeTheme.Tertiary);
                pgb2.SurroundColors = new Color[] { Color.Transparent };
                g.FillPath(pgb2, gp2);
            }
        }
        using (GraphicsPath gp3 = new GraphicsPath()) {
            gp3.AddEllipse(ClientSize.Width / 2 - 280, -210, 620, 440);
            using (PathGradientBrush pgb3 = new PathGradientBrush(gp3)) {
                pgb3.CenterColor = Color.FromArgb(72, activeTheme.Secondary);
                pgb3.SurroundColors = new Color[] { Color.Transparent };
                g.FillPath(pgb3, gp3);
            }
        }
    }

    void BuildUI() {
        // 1. Integrated Frosted-Glass Title Bar (replaces ugly native OS title bar!)
        titleBar = new GlassCard {
            CornerRadius = 0,
            FillColor = Color.FromArgb(95, 24, 21, 44),
            BorderColor = Color.FromArgb(24, 255, 255, 255),
            RimTopAlpha = 60,
            SheenAlpha = 32,
            DrawBottomHighlight = true
        };
        this.Controls.Add(titleBar);
        AttachDrag(titleBar);

        appLogo = new PictureBox {
            Location = new Point(14, 9), Size = new Size(22, 22), BackColor = Color.Transparent, SizeMode = PictureBoxSizeMode.Zoom
        };
        AttachDrag(appLogo);
        titleBar.Controls.Add(appLogo);

        lblTitleBarText = new Label {
            Text = "AuraPlayer", Location = new Point(44, 0), Size = new Size(110, 40),
            TextAlign = ContentAlignment.MiddleLeft,
            Font = new Font("Segoe UI Semibold", 9.8f), ForeColor = colText, BackColor = Color.Transparent
        };
        AttachDrag(lblTitleBarText);
        titleBar.Controls.Add(lblTitleBarText);

        lblTitleBarNow = new Label {
            Text = "Cozy glass media player", AutoSize = false,
            TextAlign = ContentAlignment.MiddleCenter,
            Font = new Font("Segoe UI", 8.5f), ForeColor = Color.FromArgb(185, colDim), BackColor = Color.Transparent, AutoEllipsis = true
        };
        AttachDrag(lblTitleBarNow);
        titleBar.Controls.Add(lblTitleBarNow);

        btnMin = new PillButton {
            Text = "", IconType = "min", IconSize = 11f, Size = new Size(34, 26), CornerRadius = 10,
            NormalBg = Color.FromArgb(0, 0, 0, 0), HoverBg = Color.FromArgb(55, 255, 255, 255),
            RimColor = Color.FromArgb(0, 255, 255, 255), TextColor = Color.FromArgb(220, 218, 236)
        };
        btnMax = new PillButton {
            Text = "", IconType = "max", IconSize = 10.5f, Size = new Size(34, 26), CornerRadius = 10,
            NormalBg = Color.FromArgb(0, 0, 0, 0), HoverBg = Color.FromArgb(55, 255, 255, 255),
            RimColor = Color.FromArgb(0, 255, 255, 255), TextColor = Color.FromArgb(220, 218, 236)
        };
        btnClose = new PillButton {
            Text = "", IconType = "close", IconSize = 11f, Size = new Size(34, 26), CornerRadius = 10,
            NormalBg = Color.FromArgb(0, 0, 0, 0), HoverBg = Color.FromArgb(215, 225, 72, 102),
            RimColor = Color.FromArgb(0, 255, 255, 255), TextColor = Color.FromArgb(220, 218, 236)
        };
        btnMin.Click += (s, e) => this.WindowState = FormWindowState.Minimized;
        btnMax.Click += (s, e) => ToggleMaximize();
        btnClose.Click += (s, e) => this.Close();
        tips.SetToolTip(btnMin, "Minimize");
        tips.SetToolTip(btnMax, "Maximize");
        tips.SetToolTip(btnClose, "Close");
        titleBar.Controls.AddRange(new Control[] { btnMin, btnMax, btnClose });

        // 2. Comfy Floating Glass Nav Pill Bar
        navBar = new GlassCard { CornerRadius = 22, FillColor = Color.FromArgb(132, 22, 20, 38), SheenAlpha = 22 };
        navBar.MouseDown += (s, e) => HidePopovers();
        this.Controls.Add(navBar);

        tabAll = new PillButton { Text = "Library", IconType = "library", IconSize = 14.5f, FillIconWhenActive = true, IsActive = false, ShowBadge = true, BadgeCount = 0, CornerRadius = 18 };
        tabMusic = new PillButton { Text = "Music", IconType = "music", IconSize = 14.5f, FillIconWhenActive = true, ShowBadge = true, BadgeCount = 0, CornerRadius = 18 };
        tabVideo = new PillButton { Text = "Videos", IconType = "video", IconSize = 14.5f, FillIconWhenActive = true, ShowBadge = true, BadgeCount = 0, CornerRadius = 18 };
        tabRecent = new PillButton { Text = "Recent", IconType = "clock", IconSize = 14.5f, IsActive = true, ShowBadge = true, BadgeCount = 0, CornerRadius = 18 };
        tabRecent.Click += (s, e) => SwitchTab("recent", tabRecent);
        tabFav = new PillButton { Text = "Favorites", IconType = "heart", IconSize = 14.5f, FillIconWhenActive = true, ShowBadge = true, BadgeCount = 0, CornerRadius = 18 };

        tabAll.Click += (s, e) => SwitchTab("all", tabAll);
        tabMusic.Click += (s, e) => SwitchTab("audio", tabMusic);
        tabVideo.Click += (s, e) => SwitchTab("video", tabVideo);
        tabFav.Click += (s, e) => SwitchTab("fav", tabFav);
        navBar.Controls.AddRange(new Control[] { tabAll, tabMusic, tabVideo, tabFav, tabRecent });

        // Rounded Glass Search Pill (no ugly WinForms FixedSingle border!)
        searchPill = new GlassCard {
            CornerRadius = 18, FillColor = Color.FromArgb(245, 26, 24, 44), BorderColor = Color.FromArgb(76, 255, 255, 255),
            RimTopAlpha = 55, SheenAlpha = 0, Visible = false
        };
        searchBox = new TextBox {
            BorderStyle = BorderStyle.None, BackColor = Color.FromArgb(26, 24, 44), ForeColor = colText,
            Font = new Font("Segoe UI", 9.5f), Location = new Point(14, 11), Width = 140
        };
        searchBox.TextChanged += (s, e) => RenderList();
        btnClearSearch = new PillButton {
            Text = "", IconType = "close", IconSize = 10f, Size = new Size(22, 22), CornerRadius = 11,
            NormalBg = Color.FromArgb(30, 255, 255, 255), HoverBg = Color.FromArgb(70, 255, 255, 255),
            RimColor = Color.FromArgb(0, 255, 255, 255), TextColor = colDim
        };
        btnClearSearch.Click += (s, e) => { searchBox.Text = ""; searchPill.Visible = false; LayoutAll(); };
        searchPill.Controls.Add(searchBox);
        searchPill.Controls.Add(btnClearSearch);

        btnSearchIcon = new PillButton {
            Text = "", IconType = "search", IconSize = 15.5f, Size = new Size(38, 38), CornerRadius = 19,
            NormalBg = Color.FromArgb(72, 42, 40, 68), HoverBg = Color.FromArgb(130, 72, 68, 114)
        };
        btnSearchIcon.Click += (s, e) => {
            searchPill.Visible = !searchPill.Visible;
            LayoutAll();
            if (searchPill.Visible) { searchPill.BringToFront(); searchBox.Focus(); }
            else { searchBox.Text = ""; }
        };
        tips.SetToolTip(btnSearchIcon, "Search library");

        btnOpenFolder = new PillButton {
            Text = "Add Folder", IconType = "folder", IconSize = 15f, CornerRadius = 18,
            IsGradientFill = true, TextColor = Color.White
        };
        btnOpenFolder.Click += (s, e) => PickFolder();
        tips.SetToolTip(btnOpenFolder, "Import a music or video folder");

        btnAddFiles = new PillButton {
            Text = "", IconType = "files", IconSize = 16.5f, Size = new Size(38, 38), CornerRadius = 19,
            NormalBg = Color.FromArgb(72, 42, 40, 68), HoverBg = Color.FromArgb(130, 72, 68, 114)
        };
        btnAddFiles.Click += (s, e) => PickFiles();
        tips.SetToolTip(btnAddFiles, "Add individual files");

        btnSettings = new PillButton {
            Text = "", IconType = "settings", IconSize = 16.5f, Size = new Size(38, 38), CornerRadius = 19,
            NormalBg = Color.FromArgb(72, 42, 40, 68), HoverBg = Color.FromArgb(130, 72, 68, 114)
        };
        btnSettings.Click += (s, e) => {
            speedCard.Visible = false;
            settingsCard.Visible = !settingsCard.Visible;
            if (settingsCard.Visible) settingsCard.BringToFront();
        };
        tips.SetToolTip(btnSettings, "Mood themes & glassiness");

        navBar.Controls.AddRange(new Control[] { searchPill, btnSearchIcon, btnOpenFolder, btnAddFiles, btnSettings });

        // 3. Settings Glass Popover (Mood Themes + Real Window Glassiness Slider!)
        settingsCard = new GlassCard {
            Size = new Size(268, 178), CornerRadius = 20,
            FillColor = Color.FromArgb(236, 20, 18, 36), BorderColor = Color.FromArgb(85, 255, 255, 255),
            RimTopAlpha = 95, SheenAlpha = 20, Visible = false
        };
        Label lblSet = new Label {
            Text = "MOOD & AMBIENCE", Location = new Point(16, 12), AutoSize = true,
            Font = new Font("Segoe UI Semibold", 7.8f), ForeColor = colDim, BackColor = Color.Transparent
        };
        settingsCard.Controls.Add(lblSet);

        for (int i = 0; i < themes.Length; i++) {
            MoodTheme mt = themes[i];
            PillButton mb = new PillButton {
                Text = mt.Name, Size = new Size(112, 32), CornerRadius = 12,
                Location = new Point(16 + (i % 2) * 124, 34 + (i / 2) * 38),
                NormalBg = Color.FromArgb(46, mt.Accent), HoverBg = Color.FromArgb(95, mt.Accent),
                ActiveBg = Color.FromArgb(120, mt.Accent), ActiveRim = mt.Accent,
                TextColor = Color.FromArgb(245, 243, 255), Tag = mt,
                IsActive = (i == 0)
            };
            mb.Paint += (s, pe) => {
                PillButton self = (PillButton)s;
                MoodTheme th = (MoodTheme)self.Tag;
                pe.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
                using (SolidBrush dot = new SolidBrush(th.Accent)) {
                    pe.Graphics.FillEllipse(dot, 10, 12, 8, 8);
                }
            };
            mb.Click += (s, e) => {
                ApplyTheme(mt);
                settingsCard.Visible = false;
            };
            moodButtons.Add(mb);
            settingsCard.Controls.Add(mb);
        }

        Label lblGlass = new Label {
            Text = "WINDOW GLASSINESS", Location = new Point(16, 118), AutoSize = true,
            Font = new Font("Segoe UI Semibold", 7.8f), ForeColor = colDim, BackColor = Color.Transparent
        };
        lblGlassPct = new Label {
            Text = "96%", Location = new Point(208, 117), Size = new Size(44, 16), TextAlign = ContentAlignment.MiddleRight,
            Font = new Font("Segoe UI Semibold", 8f), ForeColor = colText, BackColor = Color.Transparent
        };
        glassSlider = new NeonSlider {
            Location = new Point(16, 140), Size = new Size(236, 20), Maximum = 18, Value = 14
        };
        glassSlider.ValueScrolled += (s, e) => {
            int pct = 82 + (int)Math.Round(glassSlider.Value);
            if (pct > 100) pct = 100;
            this.Opacity = pct / 100.0;
            lblGlassPct.Text = pct + "%";
        };
        settingsCard.Controls.AddRange(new Control[] { lblGlass, lblGlassPct, glassSlider });
        this.Controls.Add(settingsCard);

        // 4. Custom Glassy Speed Popover (replaces ugly native white ComboBox!)
        speedCard = new GlassCard {
            Size = new Size(106, 184), CornerRadius = 16,
            FillColor = Color.FromArgb(240, 20, 18, 36), BorderColor = Color.FromArgb(88, 255, 255, 255),
            RimTopAlpha = 95, SheenAlpha = 18, Visible = false
        };
        for (int i = 0; i < speedOptions.Length; i++) {
            double sp = speedOptions[i];
            string label = sp.ToString("0.##", System.Globalization.CultureInfo.InvariantCulture) + "x";
            PillButton sb = new PillButton {
                Text = label, Size = new Size(90, 30), CornerRadius = 10,
                Location = new Point(8, 9 + i * 34),
                NormalBg = Color.FromArgb(0, 0, 0, 0), HoverBg = Color.FromArgb(55, 255, 255, 255),
                RimColor = Color.FromArgb(0, 255, 255, 255), TextColor = colText,
                IsActive = (Math.Abs(sp - 1.0) < 0.01), Tag = sp
            };
            sb.Click += (s, e) => {
                speedVal = sp;
                btnSpeed.Text = label;
                btnSpeed.Invalidate();
                foreach (PillButton b in speedButtons) {
                    b.IsActive = (Math.Abs((double)b.Tag - sp) < 0.01);
                    b.Invalidate();
                }
                if (mediaEngine != null) mediaEngine.SetSpeed(speedVal); SaveAuraState();
                speedCard.Visible = false;
            };
            speedButtons.Add(sb);
            speedCard.Controls.Add(sb);
        }
        this.Controls.Add(speedCard);

        // 5. Left Library Glass Panel
        leftCard = new GlassCard { CornerRadius = 24, FillColor = Color.FromArgb(132, 22, 20, 38), SheenAlpha = 20 };
        leftCard.MouseDown += (s, e) => HidePopovers();
        this.Controls.Add(leftCard);

        albumBadge = new AlbumArtBadge { Location = new Point(22, 22), Size = new Size(106, 106) };
        leftCard.Controls.Add(albumBadge);

        lblMoodPill = new Label {
            Text = "●  Dreamy", Location = new Point(146, 24), AutoSize = true,
            Font = new Font("Segoe UI Semibold", 8.8f), ForeColor = activeTheme.Accent, BackColor = Color.Transparent, Cursor = Cursors.Hand
        };
        lblMoodPill.Click += (s, e) => {
            speedCard.Visible = false;
            settingsCard.Visible = !settingsCard.Visible;
            if (settingsCard.Visible) settingsCard.BringToFront();
        };
        lblHeroTitle = new Label {
            Text = "Local Collection", Location = new Point(144, 44), Size = new Size(520, 36),
            Font = new Font("Segoe UI Semibold", 19.5f), ForeColor = colText, BackColor = Color.Transparent, AutoEllipsis = true
        };
        lblHeroSub = new Label {
            Text = "0 items  •  Drag & drop media or pick a folder", Location = new Point(146, 80), AutoSize = true,
            Font = new Font("Segoe UI", 9f), ForeColor = colDim, BackColor = Color.Transparent
        };
        btnPlayAll = new PillButton {
            Text = "Play All", IconType = "play", IconSize = 11.5f, Location = new Point(146, 104), Size = new Size(104, 32),
            CornerRadius = 16, IsGradientFill = true, TextColor = Color.White
        };
        btnPlayAll.Click += (s, e) => { if (filtered.Count > 0) PlayTrack(filtered[0]); };

        leftCard.Controls.AddRange(new Control[] { lblMoodPill, lblHeroTitle, lblHeroSub, btnPlayAll });

        songList = new SmoothSongList();
        songList.TrackDoubleClicked += (item) => PlayTrack(item);
        songList.FavoriteToggled += (item) => {
            SaveAuraState();
            UpdateCounts();
            UpdateDeckFav();
        };
        songList.EmptyOpenRequested += () => PickFolder();
        songList.MouseDown += (s, e) => HidePopovers();
        leftCard.Controls.Add(songList);

        // 6. Right "Now Playing" Glass Deck
        rightCard = new GlassCard { CornerRadius = 24, FillColor = Color.FromArgb(136, 22, 20, 38), SheenAlpha = 22 };
        rightCard.MouseDown += (s, e) => HidePopovers();
        this.Controls.Add(rightCard);

        Label lblNpHeader = new Label {
            Text = "NOW PLAYING", Location = new Point(22, 18), AutoSize = true,
            Font = new Font("Segoe UI Semibold", 7.8f), ForeColor = colDim, BackColor = Color.Transparent
        };
        lblDeckBadge = new Label {
            Text = "Dreamy", Location = new Point(250, 17), Size = new Size(92, 18), TextAlign = ContentAlignment.MiddleRight,
            Font = new Font("Segoe UI Semibold", 8.5f), ForeColor = activeTheme.Accent, BackColor = Color.Transparent
        };
        rightCard.Controls.Add(lblNpHeader);
        rightCard.Controls.Add(lblDeckBadge);

        vinylStage = new VinylStage { Location = new Point(20, 44), Size = new Size(332, 220) };
        rightCard.Controls.Add(vinylStage);

        videoHost = new Panel {
            Location = new Point(20, 44), Size = new Size(332, 220), BackColor = Color.Black, Visible = false
        };
        btnFullscreen = new PillButton {
            Text = "", IconType = "fullscreen", IconSize = 14f, Location = new Point(288, 10), Size = new Size(34, 30),
            NormalBg = Color.FromArgb(150, 22, 20, 36), HoverBg = Color.FromArgb(200, 42, 40, 68), CornerRadius = 10
        };
        tips.SetToolTip(btnFullscreen, "Toggle fullscreen");
        btnFullscreen.Click += (s, e) => ToggleFullscreen();

        btnBackToVinyl = new PillButton {
            Text = "Vinyl", IconType = "vinyl", IconSize = 13f, Location = new Point(10, 10), Size = new Size(82, 30),
            NormalBg = Color.FromArgb(150, 22, 20, 36), HoverBg = Color.FromArgb(200, 42, 40, 68), CornerRadius = 10
        };
        btnBackToVinyl.Click += (s, e) => {
            if (isFullscreen) ToggleFullscreen();
            Mci("stop aura");
            isPlaying = false;
            isVideoMode = false;
            vinylStage.IsSpinning = false;
            albumBadge.IsPlaying = false;
            albumBadge.Invalidate();
            videoHost.Visible = false;
            vinylStage.Visible = true;
            btnPlay.IconType = "play";
            btnPlay.Invalidate();
        };
        videoHost.Controls.Add(btnFullscreen);
        videoHost.Controls.Add(btnBackToVinyl);
        videoHost.Resize += (s, e) => ResizeVideo();
        rightCard.Controls.Add(videoHost);

        lblNpTitle = new Label {
            Text = "Ready to Play", Location = new Point(22, 274), Size = new Size(286, 26),
            Font = new Font("Segoe UI Semibold", 12f), ForeColor = colText, BackColor = Color.Transparent, AutoEllipsis = true
        };
        lblNpSub = new Label {
            Text = "Comfy Vinyl + Waveform Engine", Location = new Point(22, 300), Size = new Size(286, 18),
            Font = new Font("Segoe UI", 8.6f), ForeColor = colDim, BackColor = Color.Transparent, AutoEllipsis = true
        };
        btnDeckFav = new PillButton {
            Text = "", IconType = "heart_outline", IconSize = 16.5f, Size = new Size(34, 34), CornerRadius = 17,
            NormalBg = Color.FromArgb(0, 0, 0, 0), HoverBg = Color.FromArgb(38, 255, 255, 255),
            RimColor = Color.FromArgb(0, 255, 255, 255), TextColor = colDim
        };
        btnDeckFav.Click += (s, e) => {
            if (activeTrack == null) return;
            activeTrack.IsFav = !activeTrack.IsFav;
            UpdateDeckFav();
            UpdateCounts();
            songList.Invalidate();
        };
        tips.SetToolTip(btnDeckFav, "Favorite current track");
        rightCard.Controls.AddRange(new Control[] { lblNpTitle, lblNpSub, btnDeckFav });

        waveCanvas = new WaveformCanvas { Location = new Point(20, 326), Size = new Size(332, 68) };
        rightCard.Controls.Add(waveCanvas);

        seekSlider = new NeonSlider { Location = new Point(20, 408), Size = new Size(332, 20), Maximum = 1000 };
        seekSlider.ValueScrolled += (s, e) => {
            if (mediaEngine != null && mediaEngine.Duration > 0) {
                mediaEngine.Seek(mediaEngine.Duration * (seekSlider.Value / 1000.0));
            }
        };
        lblCur = new Label { Text = "0:00", Location = new Point(20, 428), Size = new Size(50, 16), Font = new Font("Segoe UI", 8f), ForeColor = colDim, BackColor = Color.Transparent };
        lblDur = new Label { Text = "0:00", Location = new Point(302, 428), Size = new Size(50, 16), TextAlign = ContentAlignment.MiddleRight, Font = new Font("Segoe UI", 8f), ForeColor = colDim, BackColor = Color.Transparent };
        rightCard.Controls.AddRange(new Control[] { seekSlider, lblCur, lblDur });

        btnShuffle = new PillButton {
            Text = "", IconType = "shuffle", IconSize = 15f, Size = new Size(38, 38), CornerRadius = 19,
            NormalBg = Color.FromArgb(42, 255, 255, 255), HoverBg = Color.FromArgb(80, 255, 255, 255),
            ShowActiveDot = true
        };
        btnPrev = new PillButton {
            Text = "", IconType = "prev", IconSize = 16f, Size = new Size(42, 42), CornerRadius = 21,
            NormalBg = Color.FromArgb(52, 255, 255, 255), HoverBg = Color.FromArgb(95, 255, 255, 255)
        };
        btnPlay = new PillButton {
            Text = "", IconType = "play", IconSize = 20f, Size = new Size(56, 56), CornerRadius = 28,
            IsGradientFill = true, TextColor = Color.White
        };
        btnNext = new PillButton {
            Text = "", IconType = "next", IconSize = 16f, Size = new Size(42, 42), CornerRadius = 21,
            NormalBg = Color.FromArgb(52, 255, 255, 255), HoverBg = Color.FromArgb(95, 255, 255, 255)
        };
        btnLoop = new PillButton {
            Text = "", IconType = "loop", IconSize = 15f, Size = new Size(38, 38), CornerRadius = 19,
            NormalBg = Color.FromArgb(42, 255, 255, 255), HoverBg = Color.FromArgb(80, 255, 255, 255),
            ShowActiveDot = true
        };

        btnShuffle.Click += (s, e) => { isShuffle = !isShuffle; btnShuffle.IsActive = isShuffle; btnShuffle.Invalidate(); };
        btnPrev.Click += (s, e) => PrevTrack();
        btnPlay.Click += (s, e) => TogglePlay();
        btnNext.Click += (s, e) => NextTrack();
        btnLoop.Click += (s, e) => { isLoop = !isLoop; if (mediaEngine != null) mediaEngine.SetLoopOne(isLoop); btnLoop.IsActive = isLoop; btnLoop.Invalidate(); };
        tips.SetToolTip(btnShuffle, "Shuffle");
        tips.SetToolTip(btnPrev, "Previous");
        tips.SetToolTip(btnPlay, "Play / Pause (Space)");
        tips.SetToolTip(btnNext, "Next");
        tips.SetToolTip(btnLoop, "Repeat current track");

        rightCard.Controls.AddRange(new Control[] { btnShuffle, btnPrev, btnPlay, btnNext, btnLoop });

        // Bottom Comfy Glass Speed Pill + Modern Speaker Mute + Volume Slider
        btnSpeed = new PillButton {
            Text = "1.0x", IconType = "speed", IconSize = 14f, RightChevronIcon = "chevron_up",
            Size = new Size(106, 32), CornerRadius = 16,
            NormalBg = Color.FromArgb(60, 255, 255, 255), HoverBg = Color.FromArgb(100, 255, 255, 255),
            RimColor = Color.FromArgb(55, 255, 255, 255), TextColor = colText
        };
        btnSpeed.Click += (s, e) => {
            settingsCard.Visible = false;
            PositionSpeedCard();
            speedCard.Visible = !speedCard.Visible;
            if (speedCard.Visible) speedCard.BringToFront();
        };
        tips.SetToolTip(btnSpeed, "Playback speed");

        btnMute = new PillButton {
            Text = "", IconType = "volume_high", IconSize = 16f, Size = new Size(32, 32), CornerRadius = 16,
            NormalBg = Color.FromArgb(0, 0, 0, 0), HoverBg = Color.FromArgb(44, 255, 255, 255),
            RimColor = Color.FromArgb(0, 255, 255, 255), TextColor = Color.FromArgb(215, 212, 235)
        };
        btnMute.Click += (s, e) => ToggleMute();
        tips.SetToolTip(btnMute, "Mute / Unmute");

        volSlider = new NeonSlider { Size = new Size(134, 20), Maximum = 100, Value = 85 };
        volSlider.ValueScrolled += (s, e) => {
            if (volSlider.Value > 0) { isMuted = false; lastVolume = volSlider.Value; }
            UpdateVolumeIcon();
            if (mediaEngine != null) mediaEngine.SetVolume((int)volSlider.Value);
        };
        rightCard.Controls.AddRange(new Control[] { btnSpeed, btnMute, volSlider });
    }

    void UpdateVolumeIcon() {
        if (isMuted || volSlider.Value <= 0.5) btnMute.IconType = "volume_mute";
        else if (volSlider.Value < 50) btnMute.IconType = "volume_low";
        else btnMute.IconType = "volume_high";
        btnMute.Invalidate();
    }

    void ToggleMute() {
        if (isMuted) {
            isMuted = false;
            volSlider.Value = Math.Max(10, lastVolume);
        } else {
            lastVolume = volSlider.Value;
            isMuted = true;
            volSlider.Value = 0;
        }
        UpdateVolumeIcon();
        if (mediaEngine != null) mediaEngine.SetVolume((int)volSlider.Value);
    }

    void UpdateDeckFav() {
        bool f = (activeTrack != null && activeTrack.IsFav);
        btnDeckFav.IconType = f ? "heart" : "heart_outline";
        btnDeckFav.TextColor = f ? activeTheme.Secondary : colDim;
        btnDeckFav.IsActive = f;
        btnDeckFav.ActiveBg = Color.FromArgb(0, 0, 0, 0);
        btnDeckFav.ActiveRim = Color.FromArgb(0, 0, 0, 0);
        btnDeckFav.ActiveText = activeTheme.Secondary;
        btnDeckFav.FillIconWhenActive = true;
        btnDeckFav.Invalidate();
    }

    void PositionSpeedCard() {
        if (!rightCard.IsHandleCreated || !this.IsHandleCreated) return;
        Point scr = rightCard.PointToScreen(new Point(btnSpeed.Left, btnSpeed.Top));
        Point fm = this.PointToClient(scr);
        speedCard.Location = new Point(fm.X, fm.Y - speedCard.Height - 8);
    }

    void LayoutAll() {
        if (ClientSize.Width <= 0 || ClientSize.Height <= 0) return;

        // 1. Integrated Glassy Title Bar
        titleBar.Bounds = new Rectangle(0, 0, ClientSize.Width, 40);
        btnClose.Location = new Point(titleBar.Width - 44, 7);
        btnMax.Location = new Point(btnClose.Left - 38, 7);
        btnMin.Location = new Point(btnMax.Left - 38, 7);
        int centerW = Math.Max(120, titleBar.Width - 360);
        lblTitleBarNow.Bounds = new Rectangle((titleBar.Width - centerW) / 2, 0, centerW, 40);

        int pad = 16;
        int navH = 58;
        navBar.Bounds = new Rectangle(pad, titleBar.Bottom + 12, ClientSize.Width - pad * 2, navH);

        // Left Nav Tabs (clean modern icons + soft pill count badges)
        int x = 12;
        tabRecent.Bounds = new Rectangle(x, 10, 112, 38); x += 120;
        tabAll.Bounds = new Rectangle(x, 10, 120, 38); x += 128;
        tabMusic.Bounds = new Rectangle(x, 10, 110, 38); x += 118;
        tabVideo.Bounds = new Rectangle(x, 10, 112, 38); x += 120;
        tabFav.Bounds = new Rectangle(x, 10, 124, 38);

        // Right Actions
        btnSettings.Location = new Point(navBar.Width - 50, 10);
        btnAddFiles.Location = new Point(btnSettings.Left - 46, 10);
        btnOpenFolder.Bounds = new Rectangle(btnAddFiles.Left - 132, 10, 124, 38);
        btnSearchIcon.Location = new Point(btnOpenFolder.Left - 46, 10);

        if (searchPill.Visible) {
            int maxW = btnSearchIcon.Left - tabFav.Right - 20;
            int sw = Math.Min(210, Math.Max(110, maxW));
            searchPill.Bounds = new Rectangle(btnSearchIcon.Left - sw - 8, 10, sw, 38);
            btnClearSearch.Location = new Point(sw - 30, 8);
            searchBox.Bounds = new Rectangle(14, 11, Math.Max(56, sw - 50), 20);
        }

        settingsCard.Location = new Point(ClientSize.Width - settingsCard.Width - pad, navBar.Bottom + 8);

        int bodyY = navBar.Bottom + pad;
        int bodyH = ClientSize.Height - bodyY - pad;
        int rightW = 376;

        rightCard.Bounds = new Rectangle(ClientSize.Width - rightW - pad, bodyY, rightW, bodyH);
        leftCard.Bounds = new Rectangle(pad, bodyY, rightCard.Left - pad * 2, bodyH);

        lblHeroTitle.Width = Math.Max(180, leftCard.Width - 170);
        songList.Bounds = new Rectangle(14, 148, leftCard.Width - 28, Math.Max(120, leftCard.Height - 162));

        // Right Deck Vertical Rhythm (comfy breathing room!)
        int stageH = Math.Max(180, rightCard.Height - 388);
        vinylStage.Bounds = new Rectangle(20, 44, rightCard.Width - 40, stageH);
        videoHost.Bounds = vinylStage.Bounds;
        btnFullscreen.Location = new Point(videoHost.Width - 44, 10);

        lblNpTitle.Bounds = new Rectangle(22, vinylStage.Bottom + 14, rightCard.Width - 78, 26);
        lblNpSub.Bounds = new Rectangle(22, lblNpTitle.Bottom + 2, rightCard.Width - 78, 18);
        btnDeckFav.Location = new Point(rightCard.Width - 54, vinylStage.Bottom + 16);

        waveCanvas.Bounds = new Rectangle(20, lblNpSub.Bottom + 12, rightCard.Width - 40, 68);
        seekSlider.Bounds = new Rectangle(20, waveCanvas.Bottom + 14, rightCard.Width - 40, 20);
        lblCur.Location = new Point(20, seekSlider.Bottom + 2);
        lblDur.Location = new Point(rightCard.Width - 70, seekSlider.Bottom + 2);

        int ctrlY = lblCur.Bottom + 10;
        int cx = rightCard.Width / 2;
        btnPlay.Location = new Point(cx - 28, ctrlY);
        btnPrev.Location = new Point(cx - 80, ctrlY + 7);
        btnShuffle.Location = new Point(cx - 128, ctrlY + 9);
        btnNext.Location = new Point(cx + 38, ctrlY + 7);
        btnLoop.Location = new Point(cx + 90, ctrlY + 9);

        int footY = rightCard.Height - 46;
        btnSpeed.Location = new Point(20, footY);
        volSlider.Bounds = new Rectangle(rightCard.Width - 154, footY + 6, 134, 20);
        btnMute.Location = new Point(volSlider.Left - 36, footY);

        if (speedCard.Visible) PositionSpeedCard();
    }

    void ApplyTheme(MoodTheme th) {
        activeTheme = th;
        Color c = th.Accent;
        Color s = th.Secondary;

        this.BackColor = th.BaseBot;
        lblMoodPill.Text = "●  " + th.Name;
        lblMoodPill.ForeColor = c;
        lblDeckBadge.Text = th.Name;
        lblDeckBadge.ForeColor = c;

        // Refresh custom glowing app icon inside title bar & taskbar
        if (currentAppIcon != null) { currentAppIcon.Dispose(); currentAppIcon = null; }
        currentAppIcon = GfxHelper.CreateAppIcon(c, s);
        this.Icon = currentAppIcon;
        if (appLogo.Image != null) appLogo.Image.Dispose();
        appLogo.Image = currentAppIcon.ToBitmap();

        // Active tabs & accent buttons (soft frosted glass gradient instead of harsh stark white!)
        PillButton[] navTabs = new PillButton[] { tabAll, tabMusic, tabVideo, tabFav, tabRecent };
        foreach (PillButton tb in navTabs) {
            tb.ActiveBg = Color.FromArgb(100, c);
            tb.ActiveRim = Color.FromArgb(170, GfxHelper.Shift(c, 35, 35, 25, 255));
        }

        btnOpenFolder.NormalBg = Color.FromArgb(195, c);
        btnOpenFolder.GradEndColor = Color.FromArgb(175, GfxHelper.Mix(c, s, 0.55f));
        btnOpenFolder.RimColor = Color.FromArgb(110, 255, 255, 255);

        btnPlayAll.NormalBg = Color.FromArgb(195, c);
        btnPlayAll.GradEndColor = Color.FromArgb(175, GfxHelper.Mix(c, s, 0.55f));
        btnPlayAll.RimColor = Color.FromArgb(110, 255, 255, 255);

        btnPlay.NormalBg = Color.FromArgb(220, c);
        btnPlay.GradEndColor = Color.FromArgb(210, GfxHelper.Mix(c, s, 0.65f));
        btnPlay.RimColor = Color.FromArgb(135, 255, 255, 255);

        btnShuffle.ActiveBg = Color.FromArgb(65, c);
        btnShuffle.ActiveRim = c;
        btnLoop.ActiveBg = Color.FromArgb(65, c);
        btnLoop.ActiveRim = c;

        albumBadge.AccentColor = c;
        albumBadge.SecondaryColor = s;
        songList.AccentColor = c;
        songList.SecondaryColor = s;
        vinylStage.AccentColor = c;
        vinylStage.SecondaryColor = s;
        waveCanvas.AccentColor = c;
        waveCanvas.SecondaryColor = s;
        seekSlider.AccentColor = c;
        seekSlider.SecondaryColor = s;
        volSlider.AccentColor = c;
        volSlider.SecondaryColor = s;
        glassSlider.AccentColor = c;
        glassSlider.SecondaryColor = s;

        foreach (PillButton mb in moodButtons) {
            MoodTheme mt = (MoodTheme)mb.Tag;
            mb.IsActive = (mt.Name == th.Name);
        }
        foreach (PillButton sb in speedButtons) {
            sb.ActiveBg = Color.FromArgb(72, c);
            sb.ActiveRim = Color.FromArgb(150, c);
        }

        UpdateDeckFav();
        UpdateWindowChrome();
        this.Invalidate(true);
    }

    void ToggleFullscreen() {
        isFullscreen = !isFullscreen;
        if (isFullscreen) {
            HidePopovers();
            titleBar.Visible = false;
            navBar.Visible = false;
            leftCard.Visible = false;
            this.MaximizedBounds = Screen.FromHandle(this.Handle).Bounds;
            this.WindowState = FormWindowState.Maximized;
            rightCard.Bounds = new Rectangle(0, 0, ClientSize.Width, ClientSize.Height);
            videoHost.Bounds = new Rectangle(0, 0, ClientSize.Width, ClientSize.Height);
            btnFullscreen.Location = new Point(videoHost.Width - 48, 12);
        } else {
            this.WindowState = FormWindowState.Normal;
            btnMax.IconType = "max";
            titleBar.Visible = true;
            navBar.Visible = true;
            leftCard.Visible = true;
            LayoutAll();
        }
        UpdateWindowChrome();
        ResizeVideo();
    }

    void ImportPaths(string[] paths, bool saveState = true) {
        HashSet<string> existing = new HashSet<string>(library.Select(t => t.FullPath), StringComparer.OrdinalIgnoreCase);
        int added = 0;
        foreach (string p in paths) {
            if (Directory.Exists(p)) {
                if (saveState && !savedFolders.Contains(p, StringComparer.OrdinalIgnoreCase)) savedFolders.Add(p);
                lblHeroTitle.Text = Path.GetFileName(p);
                try {
                    foreach (string f in Directory.GetFiles(p, "*.*", SearchOption.AllDirectories)) {
                        string ext = Path.GetExtension(f);
                        if ((audioExts.Contains(ext) || videoExts.Contains(ext)) && existing.Add(f)) {
                            library.Add(new TrackItem {
                                Name = Path.GetFileNameWithoutExtension(f),
                                Ext = ext.TrimStart('.').ToUpperInvariant(),
                                FullPath = f,
                                IsVideo = videoExts.Contains(ext),
                                IsFav = false
                            });
                            added++;
                        }
                    }
                } catch {}
            } else if (File.Exists(p)) {
                string ext = Path.GetExtension(p);
                if ((audioExts.Contains(ext) || videoExts.Contains(ext)) && existing.Add(p)) {
                    if (saveState && !savedFiles.Contains(p, StringComparer.OrdinalIgnoreCase)) savedFiles.Add(p);
                    library.Add(new TrackItem {
                        Name = Path.GetFileNameWithoutExtension(p),
                        Ext = ext.TrimStart('.').ToUpperInvariant(),
                        FullPath = p,
                        IsVideo = videoExts.Contains(ext),
                        IsFav = false
                    });
                    added++;
                }
            }
        }
        if (added > 0) {
            if (saveState) SaveAuraState();
            UpdateCounts();
            RenderList();
            if (activeTrack == null && filtered.Count > 0 && saveState) PlayTrack(filtered[0]);
        }
    }

    void PickFolder() {
        HidePopovers();
        using (FolderBrowserDialog fbd = new FolderBrowserDialog()) {
            fbd.Description = "Select your Music or Video folder";
            fbd.ShowNewFolderButton = false;
            if (fbd.ShowDialog() == DialogResult.OK && Directory.Exists(fbd.SelectedPath)) {
                ImportPaths(new string[] { fbd.SelectedPath });
            }
        }
    }

    void PickFiles() {
        HidePopovers();
        using (OpenFileDialog ofd = new OpenFileDialog()) {
            ofd.Title = "Select Audio or Video Files";
            ofd.Multiselect = true;
            ofd.Filter = "Media Files|*.mp3;*.wav;*.ogg;*.opus;*.flac;*.m4a;*.aac;*.wma;*.mp4;*.mkv;*.webm;*.avi;*.mov;*.wmv;*.m4v;*.3gp;*.flv;*.ts;*.m2ts;*.mts;*.mpg;*.mpeg;*.vob;*.ogv;*.asf;*.divx;*.f4v|All Files|*.*";
            if (ofd.ShowDialog() == DialogResult.OK) {
                ImportPaths(ofd.FileNames);
            }
        }
    }

    void UpdateCounts() {
        int a = library.Count(x => !x.IsVideo);
        int v = library.Count(x => x.IsVideo);
        int fv = library.Count(x => x.IsFav);
        tabAll.BadgeCount = library.Count;
        tabMusic.BadgeCount = a;
        tabVideo.BadgeCount = v;
        tabFav.BadgeCount = fv;
        tabRecent.BadgeCount = recentPaths.Count;
        lblHeroSub.Text = library.Count + " items  •  " + a + " audio, " + v + " video";
        tabAll.Invalidate(); tabMusic.Invalidate(); tabVideo.Invalidate(); tabFav.Invalidate(); tabRecent.Invalidate();
    }

    void SwitchTab(string tab, PillButton btn) {
        HidePopovers();
        currentTab = tab;
        foreach (PillButton b in new PillButton[] { tabAll, tabMusic, tabVideo, tabFav, tabRecent }) { b.IsActive = false; b.Invalidate(); }
        btn.IsActive = true;
        btn.Invalidate();
        songList.ResetScroll();
        RenderList();
    }

    void RenderList() {
        string q = searchBox.Text.Trim().ToLowerInvariant();
        if (currentTab == "recent") {
            filtered = new List<TrackItem>();
            foreach (string rp in recentPaths) {
                TrackItem match = library.FirstOrDefault(x => string.Equals(x.FullPath, rp, StringComparison.OrdinalIgnoreCase));
                if (match != null && (string.IsNullOrEmpty(q) || match.Name.ToLowerInvariant().Contains(q))) {
                    filtered.Add(match);
                }
            }
        } else {
            filtered = library.Where(x => {
                if (currentTab == "audio" && x.IsVideo) return false;
                if (currentTab == "video" && !x.IsVideo) return false;
                if (currentTab == "fav" && !x.IsFav) return false;
                if (!string.IsNullOrEmpty(q) && !x.Name.ToLowerInvariant().Contains(q)) return false;
                return true;
            }).ToList();
        }

        songList.Items = filtered;
        songList.ActiveTrack = activeTrack;
        songList.Invalidate();
    }

    void ResizeVideo() {
        if (!isVideoMode || !videoHost.Visible) return;
        int topOffset = 48;
        int w = videoHost.ClientSize.Width;
        int h = Math.Max(80, videoHost.ClientSize.Height - topOffset);
        Mci("put aura window at 0 " + topOffset + " " + w + " " + h);
    }

    
    void SaveAuraState() {
        try {
            string dir = Path.GetDirectoryName(stateFilePath);
            if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
            var lines = new List<string>();
            foreach (var f in savedFolders) lines.Add("folder=" + f);
            foreach (var f in savedFiles) lines.Add("file=" + f);
            foreach (var t in library) if (t.IsFav) lines.Add("fav=" + t.FullPath);
            foreach (var r in recentPaths) lines.Add("recent=" + r);
            lines.Add("volume=" + (volSlider != null ? ((int)volSlider.Value).ToString() : "80"));
            lines.Add("speed=" + speedVal.ToString(System.Globalization.CultureInfo.InvariantCulture));
            File.WriteAllLines(stateFilePath, lines, Encoding.UTF8);
        } catch { }
    }

    void LoadAuraState() {
        try {
            if (!File.Exists(stateFilePath)) return;
            var favs = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            recentPaths.Clear();
            foreach (var raw in File.ReadAllLines(stateFilePath, Encoding.UTF8)) {
                int eq = raw.IndexOf('=');
                if (eq <= 0) continue;
                string k = raw.Substring(0, eq).Trim().ToLowerInvariant();
                string v = raw.Substring(eq + 1).Trim();
                if (string.IsNullOrEmpty(v)) continue;
                if (k == "folder" && Directory.Exists(v) && !savedFolders.Contains(v)) savedFolders.Add(v);
                else if (k == "file" && File.Exists(v) && !savedFiles.Contains(v)) savedFiles.Add(v);
                else if (k == "fav") favs.Add(v);
                else if (k == "recent" && File.Exists(v) && !recentPaths.Contains(v)) recentPaths.Add(v);
                else if (k == "volume") { int vol; if (int.TryParse(v, out vol) && volSlider != null) volSlider.Value = Math.Max(0, Math.Min(100, vol)); }
                else if (k == "speed") { double sp; if (double.TryParse(v, System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out sp) && sp > 0) speedVal = sp; }
            }
            foreach (var t in library) if (favs.Contains(t.FullPath)) t.IsFav = true;
        } catch { }
    }

    void InitMediaEngine() {
        if (mediaEngine != null) return;
        try {
            if (!videoHost.IsHandleCreated) { IntPtr h = videoHost.Handle; }
            var mpv = new MpvEngine();
            string err = mpv.Initialize(videoHost.Handle, null);
            if (err == null) {
                mediaEngine = mpv;
                lblNpSub.Text = "libmpv Engine (All Video Formats)";
                return;
            }
            mpv.Dispose();
        } catch { }
        mediaEngine = new MciFallbackEngine(videoHost.Handle);
    }

    void PlayTrack(TrackItem item) {
        activeTrack = item;
        if (item != null && !string.IsNullOrEmpty(item.FullPath)) {
            recentPaths.RemoveAll(p => string.Equals(p, item.FullPath, StringComparison.OrdinalIgnoreCase));
            recentPaths.Insert(0, item.FullPath);
            if (recentPaths.Count > 50) recentPaths.RemoveRange(50, recentPaths.Count - 50);
            SaveAuraState();
        }
        isVideoMode = item.IsVideo;
        lblNpTitle.Text = item.Name;
        lblTitleBarNow.Text = item.Name + "  •  " + item.Ext;
        lblNpSub.Text = (item.IsVideo ? "Video  •  " : "Audio  •  ") + item.Ext;

        InitMediaEngine();
        if (item.IsVideo) {
            vinylStage.Visible = false;
            videoHost.Visible = true;
        } else {
            videoHost.Visible = false;
            vinylStage.Visible = true;
        }

        mediaEngine.SetVolume((int)volSlider.Value);
        mediaEngine.SetSpeed(speedVal);
        mediaEngine.SetLoopOne(isLoop);
        mediaEngine.Load(item.FullPath, item.IsVideo);
        isPlaying = true;
        UpdateCounts();
        vinylStage.IsSpinning = isPlaying;
        waveCanvas.IsPlaying = isPlaying;
        albumBadge.IsPlaying = isPlaying;
        albumBadge.Invalidate();
        btnPlay.IconType = isPlaying ? "pause" : "play";
        btnPlay.Invalidate();
        UpdateDeckFav();
        songList.ActiveTrack = item;
        songList.Invalidate();
    }

    void TogglePlay() {
        if (activeTrack == null) {
            if (filtered.Count > 0) PlayTrack(filtered[0]);
            return;
        }
        if (isPlaying) {
            if (mediaEngine != null) mediaEngine.SetPaused(true);
            isPlaying = false;
            btnPlay.IconType = "play";
        } else {
            if (mediaEngine != null) mediaEngine.SetPaused(false);
            isPlaying = true;
            btnPlay.IconType = "pause";
        }
        vinylStage.IsSpinning = isPlaying;
        waveCanvas.IsPlaying = isPlaying;
        albumBadge.IsPlaying = isPlaying;
        albumBadge.Invalidate();
        waveCanvas.Invalidate();
        btnPlay.Invalidate();
    }

    void StepSeek(int sec) {
        if (activeTrack == null || mediaEngine == null) return;
        double dur = mediaEngine.Duration;
        double next = Math.Max(0, Math.Min(dur > 0 ? dur : 99999, mediaEngine.Position + sec));
        mediaEngine.Seek(next);
    }

    void NextTrack() {
        if (filtered.Count == 0) return;
        int idx = filtered.IndexOf(activeTrack);
        if (isShuffle && filtered.Count > 1) {
            int r = rng.Next(filtered.Count);
            if (r == idx) r = (r + 1) % filtered.Count;
            PlayTrack(filtered[r]);
        } else {
            PlayTrack(filtered[(idx + 1) % filtered.Count]);
        }
    }

    void PrevTrack() {
        if (filtered.Count == 0) return;
        int idx = filtered.IndexOf(activeTrack);
        PlayTrack(filtered[(idx - 1 + filtered.Count) % filtered.Count]);
    }

    string FmtTime(long ms) {
        if (ms <= 0) return "0:00";
        long totalSec = ms / 1000;
        return (totalSec / 60) + ":" + (totalSec % 60).ToString("D2");
    }

    void SetupTimer() {
        animTimer = new System.Windows.Forms.Timer { Interval = 45 };
        int tickCount = 0;
        animTimer.Tick += (s, e) => {
            if (!isVideoMode) vinylStage.TickAnimation();
            waveCanvas.TickWave();

            tickCount++;
            if (tickCount % 8 == 0 && activeTrack != null) {
                if (mediaEngine != null) {
                    double posSec = mediaEngine.Position;
                    double durSec = mediaEngine.Duration;
                    if (durSec > 0) {
                        seekSlider.Value = (posSec / durSec) * 1000.0;
                        lblCur.Text = FmtTime((long)(posSec * 1000));
                        lblDur.Text = FmtTime((long)(durSec * 1000));
                    }
                    if (mediaEngine.IsEof && isPlaying) {
                        if (isLoop) PlayTrack(activeTrack);
                        else NextTrack();
                    }
                }
            }
        };
        animTimer.Start();
    }

    [STAThread]
    public static void Main() {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new AuraPlayerForm());
    }
}

'@

$outExe = Join-Path $PSScriptRoot "AuraPlayer.exe"
if (Test-Path $outExe) { Remove-Item $outExe -Force }

Write-Host "[1/2] Compiling Comfy Glass AuraPlayer v12 (AuraPlayer.exe)..." -ForegroundColor Yellow

try {
    Add-Type -TypeDefinition $csCode -ReferencedAssemblies @("System.Windows.Forms.dll", "System.Drawing.dll") -OutputAssembly $outExe -OutputType WindowsApplication -WarningAction SilentlyContinue
    if (Test-Path $outExe) {
        Unblock-File -Path $outExe -ErrorAction SilentlyContinue
        Write-Host "`n[SUCCESS] Built Comfy Glass AuraPlayer.exe!" -ForegroundColor Green
        Write-Host "Location: $outExe`n" -ForegroundColor Green
        Start-Process $outExe
    } else {
        Write-Host "[ERROR] Output file was not created." -ForegroundColor Red
    }
} catch {
    Write-Host "`n[COMPILATION ERROR]:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
}

Write-Host "`nPress any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
