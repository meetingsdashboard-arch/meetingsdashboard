// Meeting Dashboard UI library - C# 5 compatible (Windows PowerShell 5.1 / .NET Framework 4.x)
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

namespace StageUI
{
    public static class Native
    {
        [DllImport("user32.dll")]
        private static extern bool SetProcessDPIAware();
        [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
        private static extern int SetCurrentProcessExplicitAppUserModelID(string appId);

        [DllImport("kernel32.dll")]
        private static extern uint SetThreadExecutionState(uint flags);
        // ES_CONTINUOUS, plus ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED while on
        public static void KeepAwake(bool on) { SetThreadExecutionState(on ? 0x80000003u : 0x80000000u); }

        private static float scale = 1f;
        public static float Scale { get { return scale; } }

        public static float Init(string appId)
        {
            try { SetProcessDPIAware(); } catch { }
            try { if (!string.IsNullOrEmpty(appId)) SetCurrentProcessExplicitAppUserModelID(appId); } catch { }
            try { using (Graphics g = Graphics.FromHwnd(IntPtr.Zero)) { scale = g.DpiX / 96f; } } catch { scale = 1f; }
            if (scale < 1f) scale = 1f;
            return scale;
        }
        public static int S(double v) { return (int)Math.Round(v * scale); }
    }

    public static class Theme
    {
        public static Color Bg = Color.FromArgb(233, 240, 250);
        public static Color Text = Color.FromArgb(22, 36, 62);
        public static Color Muted = Color.FromArgb(98, 112, 138);
        public static Color Line = Color.FromArgb(212, 222, 236);
        public static Color Blue = Color.FromArgb(30, 108, 222);
        public static Color Red = Color.FromArgb(220, 50, 58);
        public static Color Green = Color.FromArgb(32, 158, 82);
        public static Color Orange = Color.FromArgb(240, 128, 20);
        public static Color Purple = Color.FromArgb(110, 62, 214);
        public static Color Teal = Color.FromArgb(18, 146, 118);
        public static Color Gray = Color.FromArgb(146, 156, 172);
        public static Color DisabledFill = Color.FromArgb(221, 226, 234);
        public static string IconFamily = "Segoe UI Symbol";

        private static Dictionary<string, Font> fonts = new Dictionary<string, Font>();

        public static Font F(string family, float size, FontStyle style)
        {
            if (size < 6f) size = 6f;
            string key = family + "|" + size.ToString(System.Globalization.CultureInfo.InvariantCulture) + "|" + ((int)style).ToString();
            Font f;
            if (!fonts.TryGetValue(key, out f))
            {
                try { f = new Font(family, size, style, GraphicsUnit.Point); }
                catch { f = new Font(FontFamily.GenericSansSerif, size, style, GraphicsUnit.Point); }
                fonts[key] = f;
            }
            return f;
        }
        public static Font IconFont(float size) { return F(IconFamily, size, FontStyle.Regular); }
        public static string Glyph(int codePoint) { return char.ConvertFromUtf32(codePoint); }

        public static Color Shade(Color c, float f)
        {
            if (f >= 0f)
                return Color.FromArgb(c.A, (int)(c.R + (255 - c.R) * f), (int)(c.G + (255 - c.G) * f), (int)(c.B + (255 - c.B) * f));
            f = -f;
            return Color.FromArgb(c.A, (int)(c.R * (1f - f)), (int)(c.G * (1f - f)), (int)(c.B * (1f - f)));
        }
        public static Color Alpha(Color c, int a) { return Color.FromArgb(Math.Max(0, Math.Min(255, a)), c.R, c.G, c.B); }

        public static void Hq(Graphics g)
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        }

        public static GraphicsPath Round(RectangleF r, float rad)
        {
            GraphicsPath p = new GraphicsPath();
            float d = Math.Min(rad * 2f, Math.Min(r.Width, r.Height));
            if (d <= 1f) { p.AddRectangle(r); return p; }
            p.AddArc(r.X, r.Y, d, d, 180, 90);
            p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
            p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            p.CloseFigure();
            return p;
        }
        public static GraphicsPath RoundTop(RectangleF r, float rad)
        {
            GraphicsPath p = new GraphicsPath();
            float d = Math.Min(rad * 2f, Math.Min(r.Width, r.Height * 2f));
            if (d <= 1f) { p.AddRectangle(r); return p; }
            p.AddArc(r.X, r.Y, d, d, 180, 90);
            p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            p.AddLine(r.Right, r.Bottom, r.X, r.Bottom);
            p.CloseFigure();
            return p;
        }
        public static void Text2(Graphics g, string s, Font f, Color c, RectangleF r, StringAlignment h, bool wrap)
        {
            if (string.IsNullOrEmpty(s)) return;
            using (StringFormat sf = new StringFormat())
            {
                sf.Alignment = h;
                sf.LineAlignment = StringAlignment.Center;
                sf.Trimming = StringTrimming.EllipsisCharacter;
                if (!wrap) sf.FormatFlags = StringFormatFlags.NoWrap;
                using (SolidBrush b = new SolidBrush(c)) { g.DrawString(s, f, b, r, sf); }
            }
        }
    }

    public class StageControl : Control
    {
        public StageControl()
        {
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer |
                     ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
            BackColor = Color.Transparent;
        }
        protected override void OnTextChanged(EventArgs e) { base.OnTextChanged(e); Invalidate(); }
        protected override void OnEnabledChanged(EventArgs e) { base.OnEnabledChanged(e); Invalidate(); }
    }

    /// Rounded card with optional gradient header (icon + title).
    public class RoundPanel : Panel
    {
        private string title = "";
        private string icon = "";
        private Color color1 = Theme.Blue;
        private Color color2 = Theme.Shade(Theme.Blue, -0.18f);
        private int headerHeight = 30;
        private int radius = 12;
        private bool dimmed;
        private Color bodyColor = Color.White;

        public RoundPanel()
        {
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint | ControlStyles.OptimizedDoubleBuffer |
                     ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
            BackColor = Color.Transparent;
        }
        public string Title { get { return title; } set { title = value == null ? "" : value; Invalidate(); } }
        public string Icon { get { return icon; } set { icon = value == null ? "" : value; Invalidate(); } }
        public Color Color1 { get { return color1; } set { color1 = value; Invalidate(); } }
        public Color Color2 { get { return color2; } set { color2 = value; Invalidate(); } }
        public int HeaderHeight { get { return headerHeight; } set { headerHeight = value; Invalidate(); } }
        public int Radius { get { return radius; } set { radius = value; Invalidate(); } }
        public bool Dimmed { get { return dimmed; } set { dimmed = value; Invalidate(); } }
        public Color BodyColor { get { return bodyColor; } set { bodyColor = value; Invalidate(); } }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Theme.Hq(g);
            float s = Native.Scale;
            if (Width < 20 || Height < 20) return;
            float rad = radius * s;
            float hh = headerHeight * s;
            RectangleF body = new RectangleF(1f, 1f, Width - 3f, Height - 5f);
            for (int i = 3; i >= 1; i--)
            {
                using (GraphicsPath sp = Theme.Round(new RectangleF(body.X, body.Y + i, body.Width, body.Height), rad))
                using (SolidBrush sb = new SolidBrush(Color.FromArgb(16, 20, 50, 100)))
                { g.FillPath(sb, sp); }
            }
            using (GraphicsPath p = Theme.Round(body, rad))
            {
                using (SolidBrush b = new SolidBrush(bodyColor)) { g.FillPath(b, p); }
                if (hh > 2f)
                {
                    RectangleF hr = new RectangleF(body.X, body.Y, body.Width, hh);
                    Color c1 = dimmed ? Color.FromArgb(168, 176, 190) : color1;
                    Color c2 = dimmed ? Color.FromArgb(140, 150, 166) : color2;
                    using (GraphicsPath hp = Theme.RoundTop(hr, rad))
                    using (LinearGradientBrush lb = new LinearGradientBrush(new RectangleF(hr.X, hr.Y, hr.Width + 1f, hr.Height + 1f), c1, c2, LinearGradientMode.Horizontal))
                    { g.FillPath(lb, hp); }
                    RectangleF gl = new RectangleF(hr.X, hr.Y, hr.Width, hr.Height * 0.48f);
                    using (GraphicsPath gp = Theme.RoundTop(gl, rad))
                    using (SolidBrush wb = new SolidBrush(Color.FromArgb(34, 255, 255, 255)))
                    { g.FillPath(wb, gp); }
                    float x = hr.X + 12f * s;
                    if (icon.Length > 0)
                    {
                        Font fi = Theme.IconFont(11.5f);
                        RectangleF ir = new RectangleF(x, hr.Y, 26f * s, hh);
                        Theme.Text2(g, icon, fi, Color.White, ir, StringAlignment.Center, false);
                        x += 30f * s;
                    }
                    Font tf = Theme.F("Segoe UI Semibold", 11f, FontStyle.Regular);
                    Theme.Text2(g, title, tf, Color.White, new RectangleF(x, hr.Y, hr.Right - x - 70f * s, hh), StringAlignment.Near, false);
                }
                using (Pen pen = new Pen(Color.FromArgb(200, 212, 230), 1f)) { g.DrawPath(pen, p); }
            }
        }
    }

    public enum BtnKind { Filled = 0, Light = 1, Tile = 2, TileFilled = 3, Tab = 4 }

    /// Rounded glossy button with hover, press-shrink, ripple animation, result flash and optional status LED.
    public class GlowButton : StageControl
    {
        private bool hover, down;
        private float ripple = -1f;
        private PointF rippleAt;
        private Timer anim;
        private Color flashColor = Color.Empty;
        private int flashTicks;
        private string icon = "";
        private Color baseColor = Theme.Blue;
        private BtnKind kind = BtnKind.Filled;
        private int led;
        private bool selected;
        private int radius = 10;
        private float textSize = 10f;
        private float iconSize = 13f;
        public string Payload = "";
        private Image picture;
        /// Small picture drawn in a white circle at the left side (not disposed by the button).
        public Image Picture { get { return picture; } set { picture = value; Invalidate(); } }

        public GlowButton()
        {
            SetStyle(ControlStyles.Selectable | ControlStyles.StandardClick, true);
            SetStyle(ControlStyles.StandardDoubleClick, false);
            Cursor = Cursors.Hand;
            TabStop = true;
            AccessibleRole = AccessibleRole.PushButton;
            anim = new Timer();
            anim.Interval = 16;
            anim.Tick += OnAnim;
        }
        public string Icon { get { return icon; } set { icon = value == null ? "" : value; Invalidate(); } }
        public Color BaseColor { get { return baseColor; } set { baseColor = value; Invalidate(); } }
        public BtnKind Kind { get { return kind; } set { kind = value; Invalidate(); } }
        /// 0 none, 1 green, 2 red, 3 gray, 4 amber
        public int Led { get { return led; } set { led = value; Invalidate(); } }
        /// Round icon-only button that draws a centred power symbol.
        public bool Power = false;
        private bool muted;
        /// Looks switched off but can still be clicked (e.g. "not configured yet").
        public bool Muted { get { return muted; } set { muted = value; Invalidate(); } }
        private bool off;
        /// Switched off in Settings: grey, and a click raises OffClick instead of Click.
        public bool Off { get { return off; } set { off = value; Invalidate(); } }
        public string OffTab = "";
        public event EventHandler OffClick;
        protected override void OnClick(EventArgs e)
        {
            if (off) { EventHandler h = OffClick; if (h != null) h(this, e); return; }
            base.OnClick(e);
        }
        public bool Selected { get { return selected; } set { selected = value; Invalidate(); } }
        public int Radius { get { return radius; } set { radius = value; Invalidate(); } }
        public float TextSize { get { return textSize; } set { textSize = value; Invalidate(); } }
        public float IconSize { get { return iconSize; } set { iconSize = value; Invalidate(); } }

        public void Flash(bool ok) { FlashWith(ok ? Theme.Green : Theme.Red); }
        public void FlashWith(Color c) { flashColor = c; flashTicks = 45; anim.Start(); Invalidate(); }

        private void OnAnim(object sender, EventArgs e)
        {
            bool busy = false;
            if (ripple >= 0f) { ripple += 0.065f; if (ripple > 1f) ripple = -1f; else busy = true; }
            if (flashTicks > 0) { flashTicks--; busy = true; }
            if (!busy) anim.Stop();
            Invalidate();
        }
        protected override bool IsInputKey(Keys keyData)
        {
            if (keyData == Keys.Enter || keyData == Keys.Space) return true;
            return base.IsInputKey(keyData);
        }
        protected override void OnMouseEnter(EventArgs e) { hover = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { hover = false; down = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnMouseDown(MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Left && Enabled) { down = true; Invalidate(); }
            base.OnMouseDown(e);
        }
        protected override void OnMouseUp(MouseEventArgs e)
        {
            if (down) { down = false; ripple = 0f; rippleAt = new PointF(e.X, e.Y); anim.Start(); Invalidate(); }
            base.OnMouseUp(e);
        }
        protected override void OnKeyDown(KeyEventArgs e)
        {
            if ((e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) && Enabled) { down = true; Invalidate(); }
            base.OnKeyDown(e);
        }
        protected override void OnKeyUp(KeyEventArgs e)
        {
            if ((e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) && down)
            {
                down = false; ripple = 0f; rippleAt = new PointF(Width / 2f, Height / 2f); anim.Start(); Invalidate();
                OnClick(EventArgs.Empty);
            }
            base.OnKeyUp(e);
        }
        protected override void OnGotFocus(EventArgs e) { base.OnGotFocus(e); Invalidate(); }
        protected override void OnLostFocus(EventArgs e) { base.OnLostFocus(e); Invalidate(); }
        protected override void Dispose(bool disposing)
        {
            if (disposing && anim != null) { anim.Stop(); anim.Dispose(); anim = null; }
            base.Dispose(disposing);
        }

        private static Color LedColor(int v)
        {
            if (v == 1) return Color.FromArgb(38, 200, 92);
            if (v == 2) return Color.FromArgb(232, 58, 58);
            if (v == 4) return Color.FromArgb(245, 166, 35);
            return Color.FromArgb(168, 176, 190);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Theme.Hq(g);
            float s = Native.Scale;
            bool en = Enabled && !muted && !off;
            RectangleF r = new RectangleF(1f, 1f, Width - 3f, Height - 4f);
            if (r.Width < 6f || r.Height < 6f) return;
            if (Power)
            {
                float side = Math.Min(r.Width, r.Height);
                r = new RectangleF(r.X + (r.Width - side) / 2f, r.Y + (r.Height - side) / 2f, side, side);
            }
            if (down && en) r = new RectangleF(r.X + 1.5f * s, r.Y + 2f * s, r.Width - 3f * s, r.Height - 3f * s);
            float rad = Power ? r.Height / 2f : Math.Min(radius * s, r.Height / 2f);
            bool filled = kind == BtnKind.Filled || kind == BtnKind.TileFilled || (kind == BtnKind.Tab && selected);
            Color top, bottom, border, fore, iconColor;
            if (filled)
            {
                Color b = en ? baseColor : Theme.DisabledFill;
                if (en && hover && !down) b = Theme.Shade(b, 0.10f);
                if (en && down) b = Theme.Shade(b, -0.15f);
                top = Theme.Shade(b, 0.08f);
                bottom = Theme.Shade(b, -0.12f);
                border = Theme.Shade(b, en ? -0.22f : -0.08f);
                fore = en ? Color.White : Theme.Gray;
                iconColor = fore;
            }
            else
            {
                top = Color.White;
                bottom = Color.FromArgb(240, 244, 251);
                if (en && hover) bottom = Theme.Shade(baseColor, 0.86f);
                if (en && down) { top = Theme.Shade(baseColor, 0.78f); bottom = top; }
                if (!en) { top = Color.FromArgb(245, 247, 250); bottom = top; }
                border = en ? (hover ? Theme.Shade(baseColor, 0.45f) : Theme.Line) : Color.FromArgb(225, 230, 238);
                fore = en ? Theme.Text : Theme.Gray;
                iconColor = en ? baseColor : Theme.Gray;
            }
            if (!down)
            {
                using (GraphicsPath sp = Theme.Round(new RectangleF(r.X, r.Y + 1.6f * s, r.Width, r.Height), rad))
                using (SolidBrush sb = new SolidBrush(Color.FromArgb(en ? 40 : 18, 20, 40, 80)))
                { g.FillPath(sb, sp); }
            }
            using (GraphicsPath p = Theme.Round(r, rad))
            {
                using (LinearGradientBrush lb = new LinearGradientBrush(new RectangleF(r.X, r.Y - 1f, r.Width, r.Height + 2f), top, bottom, LinearGradientMode.Vertical))
                { g.FillPath(lb, p); }
                if (filled && en && !Power)
                {
                    RectangleF gl = new RectangleF(r.X + 1f, r.Y + 1f, r.Width - 2f, r.Height * 0.46f);
                    using (GraphicsPath gp = Theme.RoundTop(gl, rad))
                    using (SolidBrush wb = new SolidBrush(Color.FromArgb(22, 255, 255, 255)))
                    { g.FillPath(wb, gp); }
                }
                if (ripple >= 0f)
                {
                    Region old = g.Clip;
                    g.SetClip(p, CombineMode.Intersect);
                    float rr = Math.Max(Width, Height) * 1.3f * ripple;
                    int a = (int)(110 * (1f - ripple));
                    Color rc = filled ? Color.FromArgb(a, 255, 255, 255) : Theme.Alpha(baseColor, a / 2);
                    using (SolidBrush rb = new SolidBrush(rc)) { g.FillEllipse(rb, rippleAt.X - rr, rippleAt.Y - rr, rr * 2f, rr * 2f); }
                    g.Clip = old;
                }
                using (Pen pen = new Pen(border, 1f)) { g.DrawPath(pen, p); }
                if (flashTicks > 0)
                {
                    int fa = (int)(255 * Math.Min(1f, flashTicks / 30f));
                    using (Pen fp = new Pen(Theme.Alpha(flashColor, fa), 2.6f * s)) { g.DrawPath(fp, p); }
                }
                if (Focused && ShowFocusCues)
                {
                    using (Pen fc = new Pen(filled ? Color.FromArgb(170, 255, 255, 255) : Theme.Alpha(baseColor, 160), 1.4f * s))
                    {
                        fc.DashStyle = DashStyle.Dot;
                        RectangleF fr = RectangleF.Inflate(r, -3f * s, -3f * s);
                        using (GraphicsPath fp2 = Theme.Round(fr, Math.Max(1f, rad - 3f * s))) { g.DrawPath(fc, fp2); }
                    }
                }
            }
            Font tf = Theme.F("Segoe UI", textSize, FontStyle.Bold);
            Font fi = Theme.IconFont(iconSize);
            bool tile = kind == BtnKind.Tile || kind == BtnKind.TileFilled;
            if (picture != null)
            {
                float d0 = r.Height - 6f * s;
                RectangleF circle = new RectangleF(r.X + 3f * s, r.Y + 3f * s, d0, d0);
                using (SolidBrush cb = new SolidBrush(Color.White)) { g.FillEllipse(cb, circle); }
                g.DrawImage(picture, RectangleF.Inflate(circle, -3f * s, -3f * s));
                r = new RectangleF(r.X + d0 + 3f * s, r.Y, r.Width - d0 - 5f * s, r.Height);
            }
            if (Power)
            {
                float cx = r.X + r.Width / 2f, cy = r.Y + r.Height / 2f, pr = r.Width * 0.24f;
                using (Pen wp = new Pen(Color.White, 2.4f * s))
                {
                    wp.StartCap = LineCap.Round; wp.EndCap = LineCap.Round;
                    g.DrawArc(wp, cx - pr, cy - pr + 1f * s, pr * 2f, pr * 2f, -53f, 286f);
                    g.DrawLine(wp, cx, cy - pr - 1f * s, cx, cy);
                }
            }
            else if (Text.Length == 0)
            {
                Theme.Text2(g, icon, fi, iconColor, r, StringAlignment.Center, false);
            }
            else if (tile)
            {
                float iconH = r.Height * 0.48f;
                if (icon.Length > 0)
                {
                    Theme.Text2(g, icon, fi, iconColor, new RectangleF(r.X, r.Y + 3f * s, r.Width, iconH), StringAlignment.Center, false);
                    Theme.Text2(g, Text, tf, fore, new RectangleF(r.X + 2f * s, r.Y + iconH, r.Width - 4f * s, r.Height - iconH - 2f * s), StringAlignment.Center, true);
                }
                else
                {
                    Theme.Text2(g, Text, tf, fore, new RectangleF(r.X + 2f * s, r.Y + 10f * s, r.Width - 4f * s, r.Height - 12f * s), StringAlignment.Center, true);
                }
            }
            else
            {
                // Fit the label: shrink the font, then drop the icon, so text is never cut.
                bool wrap = Text.IndexOf('\n') >= 0;
                float iw = icon.Length > 0 ? 20f * s : 0f;
                float gap = icon.Length > 0 ? 4f * s : 0f;
                float ledRoom = led > 0 ? 14f * s : 0f;
                float room = r.Width - iw - gap - 8f * s - ledRoom;
                float size = textSize;
                SizeF ts = g.MeasureString(Text, tf);
                while (ts.Width > room && size > 7.5f)
                {
                    size -= 0.25f;
                    tf = Theme.F("Segoe UI", size, FontStyle.Bold);
                    ts = g.MeasureString(Text, tf);
                }
                if (ts.Width > room && iw > 0f) { iw = 0f; gap = 0f; room = r.Width - 8f * s - ledRoom; }
                float textW = Math.Min(ts.Width + 2f * s, r.Width - iw - gap - 4f * s);
                float total = iw + gap + textW;
                float x0 = r.X + Math.Max(2f * s, (r.Width - ledRoom - total) / 2f);
                if (iw > 0f) Theme.Text2(g, icon, fi, iconColor, new RectangleF(x0, r.Y, iw, r.Height), StringAlignment.Center, false);
                Theme.Text2(g, Text, tf, fore, new RectangleF(x0 + iw + gap, r.Y, textW, r.Height), StringAlignment.Near, wrap);
            }
            if (led > 0)
            {
                float d = 9f * s;
                float lx = tile ? r.X + 7f * s : r.Right - d - 7f * s;
                float ly = r.Y + 6f * s;
                Color lc = LedColor(en ? led : 3);
                using (SolidBrush gb = new SolidBrush(Theme.Alpha(lc, 70))) { g.FillEllipse(gb, lx - 2.5f * s, ly - 2.5f * s, d + 5f * s, d + 5f * s); }
                using (SolidBrush lb2 = new SolidBrush(lc)) { g.FillEllipse(lb2, lx, ly, d, d); }
                using (SolidBrush hl = new SolidBrush(Color.FromArgb(150, 255, 255, 255))) { g.FillEllipse(hl, lx + d * 0.22f, ly + d * 0.15f, d * 0.4f, d * 0.32f); }
                using (Pen lp = new Pen(Color.White, 1f)) { g.DrawEllipse(lp, lx, ly, d, d); }
            }
        }
    }

    /// Status pill: dot + bold text (+ optional second line).
    public class Pill : StageControl
    {
        private Color fill = Color.FromArgb(226, 246, 233);
        private Color fore = Color.FromArgb(20, 120, 60);
        private Color dot = Theme.Green;
        private string sub = "";
        private string icon = "";
        public Color Fill { get { return fill; } set { fill = value; Invalidate(); } }
        public Color Fore { get { return fore; } set { fore = value; Invalidate(); } }
        public Color Dot { get { return dot; } set { dot = value; Invalidate(); } }
        public string SubText { get { return sub; } set { sub = value == null ? "" : value; Invalidate(); } }
        public string Icon { get { return icon; } set { icon = value == null ? "" : value; Invalidate(); } }
        public void SetState(Color fillColor, Color foreColor, Color dotColor, string text, string subText)
        {
            fill = fillColor; fore = foreColor; dot = dotColor; sub = subText == null ? "" : subText; Text = text;
            Invalidate();
        }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Theme.Hq(g);
            float s = Native.Scale;
            RectangleF r = new RectangleF(1f, 1f, Width - 3f, Height - 3f);
            if (r.Width < 6f || r.Height < 6f) return;
            float rad = sub.Length > 0 ? 12f * s : r.Height / 2f;
            using (GraphicsPath p = Theme.Round(r, rad))
            {
                using (LinearGradientBrush lb = new LinearGradientBrush(new RectangleF(r.X, r.Y - 1f, r.Width, r.Height + 2f), Theme.Shade(fill, 0.35f), fill, LinearGradientMode.Vertical))
                { g.FillPath(lb, p); }
                using (Pen pen = new Pen(Theme.Shade(fore, 0.62f), 1f)) { g.DrawPath(pen, p); }
            }
            float x = r.X + 10f * s;
            if (icon.Length > 0)
            {
                Theme.Text2(g, icon, Theme.IconFont(sub.Length > 0 ? 15f : 11f), dot, new RectangleF(x - 2f * s, r.Y, 26f * s, r.Height), StringAlignment.Center, false);
                x += 26f * s;
            }
            else
            {
                float d = 10f * s;
                using (SolidBrush gb = new SolidBrush(Theme.Alpha(dot, 60))) { g.FillEllipse(gb, x - 2f * s, r.Y + (r.Height - d) / 2f - 2f * s, d + 4f * s, d + 4f * s); }
                using (SolidBrush db = new SolidBrush(dot)) { g.FillEllipse(db, x, r.Y + (r.Height - d) / 2f, d, d); }
                x += d + 8f * s;
            }
            if (sub.Length > 0)
            {
                Theme.Text2(g, Text, Theme.F("Segoe UI", 10.5f, FontStyle.Bold), fore, new RectangleF(x, r.Y + 2f * s, r.Right - x - 6f * s, r.Height / 2f), StringAlignment.Near, false);
                Theme.Text2(g, sub, Theme.F("Segoe UI", 8.5f, FontStyle.Regular), Theme.Text, new RectangleF(x, r.Y + r.Height / 2f - 1f * s, r.Right - x - 6f * s, r.Height / 2f), StringAlignment.Near, false);
            }
            else
            {
                Theme.Text2(g, Text, Theme.F("Segoe UI", 10.5f, FontStyle.Bold), fore, new RectangleF(x, r.Y, r.Right - x - 6f * s, r.Height), StringAlignment.Near, false);
            }
        }
    }

    /// Small white tag for a card header: optional dot + coloured text.
    public class HeaderTag : StageControl
    {
        private Color fore = Theme.Gray;
        private bool dot = true;
        public bool ShowDot { get { return dot; } set { dot = value; Invalidate(); } }
        private string icon = "";
        /// Symbol drawn before the text (icon font), used instead of the dot.
        public string Icon { get { return icon; } set { icon = value == null ? "" : value; Invalidate(); } }
        public Color Fore { get { return fore; } set { fore = value; Invalidate(); } }
        public void SetState(Color color, string text) { fore = color; Text = text; Invalidate(); }
        private Timer blinkTimer;
        private bool blink, phase;
        /// Alternates between coloured text on white and white text on the colour.
        public bool Blink
        {
            get { return blink; }
            set
            {
                if (blink == value) return;
                blink = value; phase = false;
                if (blink)
                {
                    if (blinkTimer == null)
                    {
                        blinkTimer = new Timer(); blinkTimer.Interval = 600;
                        blinkTimer.Tick += delegate(object sender, EventArgs e) { phase = !phase; Invalidate(); };
                    }
                    blinkTimer.Start();
                }
                else if (blinkTimer != null) blinkTimer.Stop();
                Invalidate();
            }
        }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Theme.Hq(g);
            float s = Native.Scale;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            if (r.Width < 6f || r.Height < 6f) return;
            using (GraphicsPath p = Theme.Round(r, r.Height / 2f))
            using (SolidBrush b = new SolidBrush(blink && phase ? fore : Color.White)) { g.FillPath(b, p); }
            Color ink = blink && phase ? Color.White : fore;
            Font f = Theme.F("Segoe UI", 8.5f, FontStyle.Bold);
            bool sym = icon.Length > 0;
            float d = sym ? 16f * s : (dot ? 8f * s : 0f);
            float gap = sym ? 2f * s : (dot ? 5f * s : 0f);
            float tw = Math.Min(g.MeasureString(Text, f).Width + 2f * s, r.Width - d - gap - 4f * s);
            float x = r.X + Math.Max(2f * s, (r.Width - d - gap - tw) / 2f);
            if (sym) Theme.Text2(g, icon, Theme.IconFont(8.5f), ink, new RectangleF(x - 2f * s, r.Y, d + 4f * s, r.Height), StringAlignment.Center, false);
            else if (dot) { using (SolidBrush db = new SolidBrush(ink)) { g.FillEllipse(db, x, r.Y + (r.Height - d) / 2f, d, d); } }
            Theme.Text2(g, Text, f, ink, new RectangleF(x + d + gap, r.Y, tw, r.Height), StringAlignment.Near, false);
        }
    }

    /// Tablet battery tag: upright battery, percentage and charging bolt.
    /// Below 40% and not charging, the percentage alternates with "PLEASE CHARGE !".
    public class BatteryTag : StageControl
    {
        private int level = -1;
        private int charging = -1;
        private bool phase;
        private Timer t;
        public BatteryTag()
        {
            t = new Timer(); t.Interval = 1000;
            t.Tick += delegate(object sender, EventArgs e) { phase = !phase; Invalidate(); };
        }
        /// -1 = unknown
        public int Level { get { return level; } }
        public bool Warning { get { return level >= 0 && level < 40 && charging == 0; } }
        /// charge: -1 unknown, 0 not charging, 1 charging
        public void SetState(int percent, int charge)
        {
            level = percent; charging = charge;
            if (Warning) t.Start(); else { t.Stop(); phase = false; }
            Invalidate();
        }
        protected override void Dispose(bool disposing) { if (disposing && t != null) { t.Stop(); t.Dispose(); t = null; } base.Dispose(disposing); }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Theme.Hq(g);
            float s = Native.Scale;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            if (r.Width < 20f || r.Height < 10f) return;
            using (GraphicsPath p = Theme.Round(r, r.Height / 2f))
            using (SolidBrush b = new SolidBrush(Color.White)) { g.FillPath(b, p); }
            if (Warning && phase)
            {
                Theme.Text2(g, "PLEASE CHARGE !", Theme.F("Segoe UI", 8f, FontStyle.Bold), Theme.Red, r, StringAlignment.Center, false);
                return;
            }
            Color c = level < 0 ? Theme.Gray : (level > 40 ? Theme.Green : (level >= 20 ? Theme.Orange : Theme.Red));
            Color shell = Color.FromArgb(90, 104, 128);
            float bw = 9f * s, bh = 13f * s;
            float bx = r.X + 9f * s, by = r.Y + (r.Height - bh) / 2f + 1f * s;
            using (SolidBrush cap = new SolidBrush(shell)) { g.FillRectangle(cap, bx + bw * 0.28f, by - 2f * s, bw * 0.44f, 2f * s); }
            using (Pen pen = new Pen(shell, 1.4f * s)) { g.DrawRectangle(pen, bx, by, bw, bh); }
            if (level > 0)
            {
                float fh = Math.Max(2f * s, (bh - 3f * s) * Math.Min(level, 100) / 100f);
                using (SolidBrush fb = new SolidBrush(c)) { g.FillRectangle(fb, bx + 1.5f * s, by + bh - 1.5f * s - fh, bw - 3f * s, fh); }
            }
            Theme.Text2(g, level < 0 ? "--%" : level.ToString() + "%", Theme.F("Segoe UI", 8.5f, FontStyle.Bold), c,
                        new RectangleF(bx + bw + 3f * s, r.Y, r.Width - bw - 36f * s, r.Height), StringAlignment.Near, false);
            // charging bolt: orange = charging, grey and struck through = not charging
            float x = r.Right - 20f * s, y = r.Y + (r.Height - 14f * s) / 2f;
            PointF[] bolt = new PointF[] {
                new PointF(x + 6f * s, y), new PointF(x + 1f * s, y + 8f * s), new PointF(x + 4.5f * s, y + 8f * s),
                new PointF(x + 3f * s, y + 14f * s), new PointF(x + 10f * s, y + 5.5f * s), new PointF(x + 6f * s, y + 5.5f * s), new PointF(x + 8f * s, y) };
            Color bc = charging == 1 ? Theme.Orange : Color.FromArgb(170, 178, 192);
            using (SolidBrush bb = new SolidBrush(bc)) { g.FillPolygon(bb, bolt); }
            if (charging == 0)
            {
                using (Pen w = new Pen(Color.White, 3f * s)) { g.DrawLine(w, x, y + 1f * s, x + 11f * s, y + 13f * s); }
                using (Pen sl = new Pen(shell, 1.5f * s)) { g.DrawLine(sl, x, y + 1f * s, x + 11f * s, y + 13f * s); }
            }
        }
    }

    /// Animated ON/OFF switch.
    public class ToggleSwitch : StageControl
    {
        private bool on;
        private float knob;
        private Timer t;
        public event EventHandler CheckedChanged;
        public ToggleSwitch()
        {
            Cursor = Cursors.Hand;
            SetStyle(ControlStyles.StandardDoubleClick, false);
            t = new Timer(); t.Interval = 15;
            t.Tick += delegate(object sender, EventArgs e)
            {
                float target = on ? 1f : 0f;
                if (Math.Abs(knob - target) < 0.09f) { knob = target; t.Stop(); }
                else knob += (target > knob) ? 0.12f : -0.12f;
                Invalidate();
            };
        }
        public bool Checked
        {
            get { return on; }
            set
            {
                if (on == value) return;
                on = value; t.Start();
                EventHandler h = CheckedChanged;
                if (h != null) h(this, EventArgs.Empty);
            }
        }
        public void SetSilently(bool value) { on = value; knob = value ? 1f : 0f; Invalidate(); }
        protected override void OnClick(EventArgs e) { if (Enabled) Checked = !Checked; base.OnClick(e); }
        protected override void Dispose(bool disposing) { if (disposing && t != null) { t.Stop(); t.Dispose(); t = null; } base.Dispose(disposing); }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Theme.Hq(g);
            float s = Native.Scale;
            RectangleF r = new RectangleF(1f, 1f, Width - 3f, Height - 3f);
            if (r.Width < 10f || r.Height < 6f) return;
            Color onC = Color.FromArgb(36, 186, 90);
            Color offC = Color.FromArgb(176, 184, 198);
            Color track = Color.FromArgb(255, (int)(offC.R + (onC.R - offC.R) * knob), (int)(offC.G + (onC.G - offC.G) * knob), (int)(offC.B + (onC.B - offC.B) * knob));
            using (GraphicsPath p = Theme.Round(r, r.Height / 2f))
            {
                using (SolidBrush b = new SolidBrush(track)) { g.FillPath(b, p); }
                using (Pen pen = new Pen(Color.FromArgb(120, 255, 255, 255), 1.2f)) { g.DrawPath(pen, p); }
            }
            float d = r.Height - 4f * s;
            float kx = r.X + 2f * s + (r.Width - d - 4f * s) * knob;
            Font f = Theme.F("Segoe UI", 8f, FontStyle.Bold);
            if (knob > 0.5f) Theme.Text2(g, "ON", f, Color.White, new RectangleF(r.X + 4f * s, r.Y, r.Width - d - 6f * s, r.Height), StringAlignment.Center, false);
            else Theme.Text2(g, "OFF", f, Color.White, new RectangleF(r.X + d + 2f * s, r.Y, r.Width - d - 6f * s, r.Height), StringAlignment.Center, false);
            using (SolidBrush sh = new SolidBrush(Color.FromArgb(50, 0, 0, 0))) { g.FillEllipse(sh, kx, r.Y + 3f * s, d, d); }
            using (SolidBrush kb = new SolidBrush(Color.White)) { g.FillEllipse(kb, kx, r.Y + 2f * s, d, d); }
        }
    }

    /// Large stopwatch digits in a soft rounded box.
    public class BigClock : StageControl
    {
        private bool dim;
        public bool Dim { get { return dim; } set { dim = value; Invalidate(); } }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Theme.Hq(g);
            float s = Native.Scale;
            RectangleF r = new RectangleF(1f, 1f, Width - 3f, Height - 3f);
            if (r.Width < 10f || r.Height < 10f) return;
            using (GraphicsPath p = Theme.Round(r, 10f * s))
            {
                using (LinearGradientBrush lb = new LinearGradientBrush(new RectangleF(r.X, r.Y - 1f, r.Width, r.Height + 2f), Color.FromArgb(246, 249, 254), Color.FromArgb(226, 235, 249), LinearGradientMode.Vertical))
                { g.FillPath(lb, p); }
                using (Pen pen = new Pen(Color.FromArgb(196, 212, 236), 1f)) { g.DrawPath(pen, p); }
            }
            Theme.Text2(g, Text, Theme.F("Segoe UI", 19f, FontStyle.Bold), dim ? Theme.Gray : Theme.Text, r, StringAlignment.Center, false);
        }
    }

    /// Small always-on-top popup that never takes the keyboard focus away.
    public class PopupForm : StageForm
    {
        protected override bool ShowWithoutActivation { get { return true; } }
        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ExStyle |= 0x08000000 | 0x00000008;
                return cp;
            }
        }
    }

    /// Form with double buffering.
    public class StageForm : Form
    {
        public StageForm()
        {
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true);
            BackColor = Theme.Bg;
            AutoScaleMode = AutoScaleMode.None;
            Font = Theme.F("Segoe UI", 9.5f, FontStyle.Regular);
        }
    }

    /// Finds the Zoom meeting window and sends keyboard shortcuts to it.
    public static class ZoomWin
    {
        private delegate bool EnumProc(IntPtr h, IntPtr l);
        [DllImport("user32.dll")] private static extern bool EnumWindows(EnumProc cb, IntPtr l);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetClassName(IntPtr h, StringBuilder sb, int max);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetWindowText(IntPtr h, StringBuilder sb, int max);
        [DllImport("user32.dll")] private static extern bool IsWindowVisible(IntPtr h);
        [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
        [DllImport("user32.dll")] private static extern bool SetForegroundWindow(IntPtr h);
        [DllImport("user32.dll")] private static extern bool ShowWindow(IntPtr h, int cmd);
        [DllImport("user32.dll")] private static extern bool IsIconic(IntPtr h);
        [DllImport("user32.dll")] private static extern IntPtr GetForegroundWindow();
        [DllImport("user32.dll")] private static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);

        public static int[] ZoomPids()
        {
            List<int> ids = new List<int>();
            foreach (Process p in Process.GetProcessesByName("Zoom")) { ids.Add(p.Id); p.Dispose(); }
            return ids.ToArray();
        }

        public static IntPtr FindMeeting()
        {
            int[] ids = ZoomPids();
            if (ids.Length == 0) return IntPtr.Zero;
            List<int> pidList = new List<int>(ids);
            IntPtr best = IntPtr.Zero;
            IntPtr fallback = IntPtr.Zero;
            EnumWindows(delegate(IntPtr h, IntPtr l)
            {
                if (!IsWindowVisible(h)) return true;
                uint pid;
                GetWindowThreadProcessId(h, out pid);
                if (!pidList.Contains((int)pid)) return true;
                StringBuilder cls = new StringBuilder(256);
                GetClassName(h, cls, 256);
                if (cls.ToString() == "ZPContentViewWndClass") { best = h; return false; }
                StringBuilder tt = new StringBuilder(256);
                GetWindowText(h, tt, 256);
                if (fallback == IntPtr.Zero && tt.ToString().IndexOf("Meeting", StringComparison.OrdinalIgnoreCase) >= 0) fallback = h;
                return true;
            }, IntPtr.Zero);
            return best != IntPtr.Zero ? best : fallback;
        }

        /// Focuses the Zoom meeting window, sends SendKeys syntax keys, returns focus. False if window not focusable.
        public static bool SendTo(IntPtr h, string keys, IntPtr returnTo)
        {
            if (h == IntPtr.Zero || string.IsNullOrEmpty(keys)) return false;
            if (IsIconic(h)) ShowWindow(h, 9);
            keybd_event(0x12, 0, 0, UIntPtr.Zero);
            keybd_event(0x12, 0, 2, UIntPtr.Zero);
            SetForegroundWindow(h);
            System.Threading.Thread.Sleep(140);
            if (GetForegroundWindow() != h) return false;
            SendKeys.SendWait(keys);
            System.Threading.Thread.Sleep(80);
            if (returnTo != IntPtr.Zero) SetForegroundWindow(returnTo);
            return true;
        }

        /// For Zoom global shortcuts: send without changing focus.
        public static void SendGlobal(string keys)
        {
            if (!string.IsNullOrEmpty(keys)) SendKeys.SendWait(keys);
        }
    }

    /// Remembers the last foreground window of another process and sends key combinations (incl. Win key).
    public static class WinKeys
    {
        [DllImport("user32.dll")] private static extern IntPtr GetForegroundWindow();
        [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
        [DllImport("user32.dll")] private static extern bool SetForegroundWindow(IntPtr h);
        [DllImport("user32.dll")] private static extern bool IsWindow(IntPtr h);
        [DllImport("user32.dll")] private static extern bool IsIconic(IntPtr h);
        [DllImport("user32.dll")] private static extern bool ShowWindow(IntPtr h, int cmd);
        [DllImport("user32.dll")] private static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
        private static IntPtr last = IntPtr.Zero;
        private static readonly uint self = (uint)Process.GetCurrentProcess().Id;
        public static void Track()
        {
            IntPtr h = GetForegroundWindow();
            if (h == IntPtr.Zero) return;
            uint pid; GetWindowThreadProcessId(h, out pid);
            if (pid != self && pid != 0) last = h;
        }
        public static string LastProcessName()
        {
            if (last == IntPtr.Zero || !IsWindow(last)) return "";
            uint pid; GetWindowThreadProcessId(last, out pid);
            try { return Process.GetProcessById((int)pid).ProcessName; } catch { return ""; }
        }
        public static bool ActivateLast()
        {
            if (last == IntPtr.Zero || !IsWindow(last)) return false;
            if (IsIconic(last)) ShowWindow(last, 9);
            return SetForegroundWindow(last);
        }
        private static bool Map(string t, out byte vk, out bool ext)
        {
            vk = 0; ext = false;
            switch (t)
            {
                case "WIN": case "LWIN": vk = 0x5B; ext = true; return true;
                case "CTRL": case "CONTROL": vk = 0x11; return true;
                case "SHIFT": vk = 0x10; return true;
                case "ALT": vk = 0x12; return true;
                case "LEFT": vk = 0x25; ext = true; return true;
                case "UP": vk = 0x26; ext = true; return true;
                case "RIGHT": vk = 0x27; ext = true; return true;
                case "DOWN": vk = 0x28; ext = true; return true;
                case "HOME": vk = 0x24; ext = true; return true;
                case "END": vk = 0x23; ext = true; return true;
                case "PGUP": case "PAGEUP": vk = 0x21; ext = true; return true;
                case "PGDN": case "PAGEDOWN": vk = 0x22; ext = true; return true;
                case "DEL": case "DELETE": vk = 0x2E; ext = true; return true;
                case "INS": case "INSERT": vk = 0x2D; ext = true; return true;
                case "TAB": vk = 0x09; return true;
                case "ENTER": vk = 0x0D; return true;
                case "ESC": case "ESCAPE": vk = 0x1B; return true;
                case "SPACE": vk = 0x20; return true;
            }
            if (t.Length == 1 && ((t[0] >= 'A' && t[0] <= 'Z') || (t[0] >= '0' && t[0] <= '9'))) { vk = (byte)t[0]; return true; }
            int f;
            if (t.Length >= 2 && t[0] == 'F' && int.TryParse(t.Substring(1), out f) && f >= 1 && f <= 24) { vk = (byte)(0x6F + f); return true; }
            return false;
        }
        public static bool SendCombo(string combo)
        {
            if (string.IsNullOrEmpty(combo)) return false;
            string[] parts = combo.ToUpperInvariant().Split('+');
            List<byte> vks = new List<byte>(); List<bool> exts = new List<bool>();
            foreach (string p in parts)
            {
                byte vk; bool ext;
                if (!Map(p.Trim(), out vk, out ext)) return false;
                vks.Add(vk); exts.Add(ext);
            }
            for (int i = 0; i < vks.Count; i++) keybd_event(vks[i], 0, exts[i] ? 1u : 0u, UIntPtr.Zero);
            System.Threading.Thread.Sleep(30);
            for (int i = vks.Count - 1; i >= 0; i--) keybd_event(vks[i], 0, (exts[i] ? 1u : 0u) | 2u, UIntPtr.Zero);
            return true;
        }
    }
}
