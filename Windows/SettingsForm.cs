using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
using static KuroPaw.Ink;

namespace KuroPaw;

internal sealed class SettingsForm : Form
{
    private Options options;
    private bool updating;
    private readonly Swatch[] eyes, colors;
    private readonly RadioButton[] pointers = new RadioButton[4];
    private readonly TrackBar size, gap, volume;
    private readonly Label sizeText, gapText, volumeText;
    private readonly CheckBox shading, outline, sound, capture, quiet;
    private readonly ComboBox nap;
    private readonly Button pause;
    private readonly ToolTip hints = new();
    internal event Action<Options> Changed;
    internal event Action Preview, TogglePause, Quit;

    internal SettingsForm(Options initial, Icon icon)
    {
        options = initial;
        SuspendLayout();
        Icon = icon;
        Text = "KuroPaw";
        Font = new Font("Yu Gothic UI", 10f, FontStyle.Regular);
        BackColor = SystemColors.Window;
        ForeColor = SystemColors.WindowText;
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        AutoScaleDimensions = new SizeF(96, 96);
        AutoScaleMode = AutoScaleMode.Dpi;
        ClientSize = new Size(420, 490);

        Caption("目の色", 18);
        eyes = Palette(18, "目の色", Options.Eyes, new[] { "金色", "若葉色", "空色", "白" }, i => options.Eye = i);
        Caption("大きさ", 61);
        (size, sizeText) = Slider(61, "大きさ", 36, 112, i => options.Size = i);
        shading = Toggle("影を付ける", 24, 101, v => options.Shading = v);
        outline = Toggle("白い縁取り", 247, 101, v => options.Outline = v);
        Divider(145);

        Caption("ポインタ", 161);
        string[] names = { "標準", "点", "肉球", "毛糸玉" };
        var group = Put(new Panel(), 130, 161, 266, 34);
        for (int i = 0; i < names.Length; i++)
        {
            int index = i;
            var radio = new RadioButton
            {
                Text = names[i], Appearance = Appearance.Button, TextAlign = ContentAlignment.MiddleCenter,
                UseVisualStyleBackColor = true, Bounds = new Rectangle(i * 67, 0, 65, 34)
            };
            radio.CheckedChanged += (_, _) =>
            {
                if (radio.Checked) Edit(() => options.Pointer = (PointerMark)index);
            };
            hints.SetToolTip(radio, i == 0 ? "Windowsのカーソルを表示します。" : "中心がクリック位置です。");
            pointers[i] = radio;
            group.Controls.Add(radio);
        }
        Caption("ポインタの色", 206);
        colors = Palette(206, "ポインタの色", Options.Colors,
            new[] { "金色", "ピンク", "ミント", "水色", "紫", "白", "黒" }, i => options.Color = i);
        Caption("猫との距離", 248);
        (gap, gapText) = Slider(248, "猫との距離", 0, 72, i => options.Gap = i);
        Divider(294);

        sound = Toggle("効果音", 24, 307, v => options.SoundEnabled = v, 100);
        (volume, volumeText) = Slider(307, "音量", 0, 100, i => options.Volume = i);
        volume.MouseUp += (_, _) => Preview?.Invoke();
        Caption("お昼寝まで", 349);
        nap = Put(new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, AccessibleName = "お昼寝まで" }, 247, 352, 149, 30);
        nap.Items.AddRange(new object[] { "5秒", "10秒", "15秒", "30秒", "1分", "眠らない" });
        nap.SelectedIndexChanged += (_, _) => Edit(() => options.NapDelay = Options.NapDelays[nap.SelectedIndex]);
        capture = Toggle("スクショに写す", 24, 390, v => options.IncludeInScreenshots = v);
        quiet = Toggle("動きを控えめに", 247, 390, v => options.Quiet = v);
        hints.SetToolTip(capture, "録画や画面共有で確実に隠すには、一時停止してください。");
        Divider(433);

        pause = Command("一時停止", 24, 104, () => TogglePause?.Invoke());
        Command("初期設定に戻す", 138, 144, () => Edit(() => options = new Options()));
        Command("終了", 292, 104, () => Quit?.Invoke());
        Sync();
        ResumeLayout(true);
    }

    internal void SetPaused(bool value) => pause.Text = value ? "再開" : "一時停止";

    internal void Reveal()
    {
        if (!Visible) Show();
        if (WindowState == FormWindowState.Minimized) WindowState = FormWindowState.Normal;
        Activate();
    }

    private T Put<T>(T c, int x, int y, int width, int height) where T : Control
    {
        c.Bounds = new Rectangle(x, y, width, height);
        Controls.Add(c);
        return c;
    }

    private void Caption(string text, int y) =>
        Put(new Label { Text = text, TextAlign = ContentAlignment.MiddleLeft }, 24, y, 104, 32);

    private void Divider(int y) =>
        Put(new Panel { BackColor = SystemColors.ControlLight }, 24, y, 372, 1);

    private Button Command(string title, int x, int width, Action action)
    {
        var button = Put(new Button { Text = title, UseVisualStyleBackColor = true }, x, 446, width, 32);
        button.Click += (_, _) => action();
        return button;
    }

    private CheckBox Toggle(string title, int x, int y, Action<bool> change, int width = 149)
    {
        var box = Put(new CheckBox { Text = title }, x, y, width, 32);
        box.CheckedChanged += (_, _) => Edit(() => change(box.Checked));
        return box;
    }

    private (TrackBar, Label) Slider(int y, string title, int min, int max, Action<int> change)
    {
        var bar = Put(new TrackBar
        {
            AccessibleName = title, Minimum = min, Maximum = max, TickStyle = TickStyle.None,
            AutoSize = false, SmallChange = 1, LargeChange = 5
        }, 124, y + 4, 211, 28);
        bar.ValueChanged += (_, _) => Edit(() => change(bar.Value));
        var label = Put(new Label { TextAlign = ContentAlignment.MiddleRight }, 336, y, 60, 32);
        return (bar, label);
    }

    private Swatch[] Palette(int y, string title, int[] values, string[] labels, Action<int> change)
    {
        var buttons = new Swatch[values.Length];
        for (int i = 0; i < values.Length; i++)
        {
            int index = i;
            var button = Put(new Swatch(values[i]) { AccessibleName = title + "、" + labels[i] },
                364 - (values.Length - i - 1) * 39, y, 32, 32);
            button.Click += (_, _) => Edit(() => change(index));
            hints.SetToolTip(button, labels[i]);
            buttons[i] = button;
        }
        return buttons;
    }

    private void Edit(Action action)
    {
        if (updating) return;
        action();
        Sync();
        Changed?.Invoke(options);
    }

    private void Sync()
    {
        updating = true;
        for (int i = 0; i < eyes.Length; i++) eyes[i].Selected = i == options.Eye;
        for (int i = 0; i < colors.Length; i++) colors[i].Selected = i == options.Color;
        size.Value = options.Size;
        sizeText.Text = $"{options.Size} px";
        shading.Checked = options.Shading;
        outline.Checked = options.Outline;
        pointers[(int)options.Pointer].Checked = true;
        gap.Value = options.Gap;
        gapText.Text = $"{options.Gap} px";
        sound.Checked = options.SoundEnabled;
        volume.Value = options.Volume;
        volume.Enabled = !options.Muted;
        volumeText.Text = options.SoundEnabled ? $"{options.Volume}%" : "消音";
        nap.SelectedIndex = Array.IndexOf(Options.NapDelays, options.NapDelay);
        capture.Checked = options.IncludeInScreenshots;
        quiet.Checked = options.Quiet;
        updating = false;
    }

    protected override void OnFormClosing(FormClosingEventArgs e)
    {
        if (e.CloseReason == CloseReason.UserClosing)
        {
            e.Cancel = true;
            Hide();
        }
        base.OnFormClosing(e);
    }

    protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
    {
        if (keyData != Keys.Escape) return base.ProcessCmdKey(ref msg, keyData);
        Hide();
        return true;
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing) hints?.Dispose();
        base.Dispose(disposing);
    }

    private sealed class Swatch : Button
    {
        private readonly Color color;
        private bool selected;
        internal bool Selected
        {
            set
            {
                selected = value;
                AccessibleDescription = value ? "選択中" : "";
                Invalidate();
            }
        }

        internal Swatch(int value)
        {
            color = Rgb(value);
            FlatStyle = FlatStyle.Flat;
            FlatAppearance.BorderSize = 0;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.ScaleTransform(Width / 32f, Height / 32f);
            using var brush = new SolidBrush(color);
            g.FillEllipse(brush, 5, 5, 22, 22);
            using var line = new Pen(Color.FromArgb(65, 30, 30, 35), 0.8f);
            g.DrawEllipse(line, 5, 5, 22, 22);
            if (selected)
            {
                using var ring = new Pen(ForeColor, 1.75f);
                g.DrawEllipse(ring, 2, 2, 28, 28);
                using var check = new Shape().Move(11.5, 16).Line(15, 19.5).Line(21, 12);
                g.Stroke(check, color.GetBrightness() < 0.35 ? 0xFFFFFF : 0x191724, 2);
            }
            if (Focused && ShowFocusCues) ControlPaint.DrawFocusRectangle(g, new Rectangle(0, 0, 31, 31));
        }
    }
}
