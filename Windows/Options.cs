using System;
using System.IO;
using System.Xml;
using System.Xml.Serialization;
using static System.Math;

namespace KuroPaw;

public enum PointerMark { Standard, Dot, Paw, Yarn }

public sealed class Options
{
    internal static readonly int[] Eyes = { 0xEEC557, 0xB7DE72, 0x86D6FF, 0xFFFBEB };
    internal static readonly int[] Colors = { 0xFFCB50, 0xFF779C, 0x5DE1B8, 0x68C8FF, 0xB299FF, 0xFFFDF8, 0x09090B };
    internal static readonly int[] NapDelays = { 5, 10, 15, 30, 60, 0 };

    public int Eye = 0;
    public bool Shading = true;
    public bool Outline = true;
    public int Size = 66;
    public int Gap = 4;
    public bool Quiet;
    public int NapDelay = 10;
    public PointerMark Pointer = PointerMark.Standard;
    public int Color = 0;
    public int Volume = 30;
    public bool Muted;
    public bool IncludeInScreenshots;

    internal bool SoundEnabled
    {
        get => !Muted && Volume > 0;
        set
        {
            Muted = !value;
            if (value && Volume == 0) Volume = 30;
        }
    }

    internal int PlaybackVolume => SoundEnabled ? Volume : 0;
    internal static string FilePath => Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "KuroPaw", "settings.xml");

    private static readonly XmlSerializer Serializer = new(typeof(Options));

    internal static Options Load(string path)
    {
        try
        {
            using var reader = XmlReader.Create(path, new XmlReaderSettings { MaxCharactersInDocument = 16384 });
            var o = (Options)Serializer.Deserialize(reader);
            o.Eye = Max(0, Min(Eyes.Length - 1, o.Eye));
            o.Color = Max(0, Min(Colors.Length - 1, o.Color));
            o.Size = Max(36, Min(112, o.Size));
            o.Gap = Max(0, Min(72, o.Gap));
            o.Volume = Max(0, Min(100, o.Volume));
            if (Array.IndexOf(NapDelays, o.NapDelay) < 0) o.NapDelay = 10;
            return o;
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or XmlException or InvalidOperationException)
        {
            return new Options();
        }
    }

    internal bool Save(string path)
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            string temp = path + ".tmp";
            using (var output = File.Create(temp)) Serializer.Serialize(output, this);
            if (File.Exists(path)) File.Replace(temp, path, null);
            else File.Move(temp, path);
            return true;
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or InvalidOperationException)
        {
            return false;
        }
    }
}
