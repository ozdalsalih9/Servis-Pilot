using System.Globalization;
using System.Reflection;
using System.Text;
using MigraDoc.DocumentObjectModel;
using MigraDoc.DocumentObjectModel.Tables;
using MigraDoc.Rendering;
using PdfSharp.Fonts;
using ServisPilot.Domain.Entities;

namespace ServisPilot.Infrastructure.Services;

internal static class ServiceReportPdfDocument
{
    private const string FontFamily = "Noto Sans";
    private static readonly object FontRegistrationLock = new();
    private static bool _fontResolverRegistered;

    private static readonly Color Ink = Color.FromRgb(17, 24, 39);
    private static readonly Color Muted = Color.FromRgb(75, 85, 99);
    private static readonly Color Teal = Color.FromRgb(15, 118, 110);
    private static readonly Color TealSoft = Color.FromRgb(236, 253, 245);
    private static readonly Color Amber = Color.FromRgb(217, 119, 6);
    private static readonly Color Border = Color.FromRgb(229, 231, 235);
    private static readonly Color Surface = Color.FromRgb(248, 250, 252);

    private static readonly IReadOnlyDictionary<string, string> HeadingMap =
        new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
        {
            ["ai saha ozeti"] = "Yerel AI Özeti",
            ["yerel ai ozeti"] = "Yerel AI Özeti",
            ["tahmin edilen ariza tipi"] = "Tahmin Edilen Arıza Tipi",
            ["yerel model skorlari"] = "Yerel Model Skorları",
            ["talep / ariza tanimi"] = "Talep / Arıza Tanımı",
            ["saha notlari"] = "Saha Notları",
            ["yapilan islem ve bulgular"] = "Yapılan İşlem ve Bulgular",
            ["parca / malzeme ihtiyaci"] = "Parça / Malzeme İhtiyacı",
            ["takip aksiyonlari"] = "Takip Aksiyonları",
            ["ekler / kanitlar"] = "Ekler / Kanıtlar",
            ["teknisyen onayi"] = "Teknisyen Onayı"
        };

    public static byte[] Create(WorkOrder workOrder, ServiceReport report, string fileName)
    {
        EnsureFontResolver();

        var document = new Document();
        document.Info.Title = $"Servis Raporu - {workOrder.Code}";
        document.Info.Subject = workOrder.Title;
        document.Info.Author = "ServisPilot";

        ConfigureStyles(document);

        var section = document.AddSection();
        section.PageSetup.PageFormat = PageFormat.A4;
        section.PageSetup.TopMargin = Unit.FromCentimeter(1.35);
        section.PageSetup.BottomMargin = Unit.FromCentimeter(1.35);
        section.PageSetup.LeftMargin = Unit.FromCentimeter(1.45);
        section.PageSetup.RightMargin = Unit.FromCentimeter(1.45);

        AddFooter(section, workOrder.Code);
        AddTitleBand(section, workOrder, report);
        AddInfoTable(section, workOrder, report);

        var sections = ParseSections(report.ReportText);
        foreach (var item in sections)
        {
            AddSectionBlock(section, item.Key, item.Value);
        }

        AddSignatureBlock(section, report);

        var renderer = new PdfDocumentRenderer
        {
            Document = document
        };
        renderer.RenderDocument();
        renderer.PdfDocument.Info.Title = fileName;

        using var stream = new MemoryStream();
        renderer.PdfDocument.Save(stream, false);
        return stream.ToArray();
    }

    private static void ConfigureStyles(Document document)
    {
        var normal = document.Styles["Normal"]
            ?? throw new InvalidOperationException("MigraDoc Normal style could not be found.");
        normal.Font.Name = FontFamily;
        normal.Font.Size = 9;
        normal.Font.Color = Ink;
        normal.ParagraphFormat.LineSpacingRule = LineSpacingRule.Single;
        normal.ParagraphFormat.SpaceAfter = Unit.FromPoint(3);

        var heading = document.Styles.AddStyle("SectionHeading", "Normal");
        heading.Font.Size = 10;
        heading.Font.Bold = true;
        heading.Font.Color = Teal;
        heading.ParagraphFormat.SpaceBefore = Unit.FromPoint(8);
        heading.ParagraphFormat.SpaceAfter = Unit.FromPoint(4);

        var small = document.Styles.AddStyle("SmallMuted", "Normal");
        small.Font.Size = 7.5;
        small.Font.Color = Muted;
    }

    private static void AddFooter(Section section, string code)
    {
        var footer = section.Footers.Primary.AddParagraph();
        footer.Style = "SmallMuted";
        footer.AddText($"ServisPilot | {code}");
        footer.AddTab();
        footer.AddText("Sayfa ");
        footer.AddPageField();
        footer.AddText(" / ");
        footer.AddNumPagesField();
        footer.Format.TabStops.AddTabStop(Unit.FromCentimeter(17.2), TabAlignment.Right);
        footer.Format.Borders.Top.Width = Unit.FromPoint(0.5);
        footer.Format.Borders.Top.Color = Border;
        footer.Format.SpaceBefore = Unit.FromPoint(4);
    }

    private static void AddTitleBand(Section section, WorkOrder workOrder, ServiceReport report)
    {
        var table = section.AddTable();
        table.Borders.Width = 0;
        table.AddColumn(Unit.FromCentimeter(11.4));
        table.AddColumn(Unit.FromCentimeter(4.7));

        var row = table.AddRow();
        row.Shading.Color = Teal;
        row.TopPadding = Unit.FromCentimeter(0.28);
        row.BottomPadding = Unit.FromCentimeter(0.28);

        var titleCell = row.Cells[0];
        titleCell.VerticalAlignment = VerticalAlignment.Center;
        titleCell.Format.LeftIndent = Unit.FromCentimeter(0.1);

        var brand = titleCell.AddParagraph();
        brand.Format.Font.Color = Colors.White;
        brand.Format.Font.Size = 8;
        brand.Format.Font.Bold = true;
        brand.AddText("SERVISPILOT");

        var title = titleCell.AddParagraph();
        title.Format.Font.Color = Colors.White;
        title.Format.Font.Size = 18;
        title.Format.Font.Bold = true;
        title.Format.SpaceBefore = Unit.FromPoint(2);
        title.AddText("Servis Raporu");

        var subtitle = titleCell.AddParagraph();
        subtitle.Format.Font.Color = Color.FromRgb(209, 250, 229);
        subtitle.Format.Font.Size = 8.5;
        subtitle.AddText(workOrder.Title);

        var statusCell = row.Cells[1];
        statusCell.VerticalAlignment = VerticalAlignment.Center;
        statusCell.Format.Alignment = ParagraphAlignment.Right;

        var code = statusCell.AddParagraph();
        code.Format.Font.Color = Colors.White;
        code.Format.Font.Size = 14;
        code.Format.Font.Bold = true;
        code.AddText(workOrder.Code);

        var status = statusCell.AddParagraph();
        status.Format.Font.Color = Amber;
        status.Format.Font.Size = 9;
        status.Format.Font.Bold = true;
        status.AddText(report.Status.ToUpperInvariant());
    }

    private static void AddInfoTable(Section section, WorkOrder workOrder, ServiceReport report)
    {
        var table = section.AddTable();
        table.TopPadding = Unit.FromCentimeter(0.08);
        table.BottomPadding = Unit.FromCentimeter(0.08);
        table.Borders.Width = Unit.FromPoint(0.45);
        table.Borders.Color = Border;
        table.Shading.Color = Surface;
        table.Rows.LeftIndent = 0;
        table.AddColumn(Unit.FromCentimeter(2.5));
        table.AddColumn(Unit.FromCentimeter(5.6));
        table.AddColumn(Unit.FromCentimeter(2.5));
        table.AddColumn(Unit.FromCentimeter(5.5));

        AddInfoRow(table, "Müşteri", workOrder.CustomerName, "Lokasyon", workOrder.LocationText);
        AddInfoRow(table, "Cihaz", workOrder.AssetName ?? "Belirtilmedi", "Seri No", workOrder.SerialNumber ?? "Belirtilmedi");
        AddInfoRow(table, "Öncelik", workOrder.Priority.ToString(), "Durum", workOrder.Status.ToString());
        AddInfoRow(table, "Oluşturma", FormatDate(report.CreatedAt), "Onay", FormatDate(report.ApprovedAt));

        var spacer = section.AddParagraph();
        spacer.Format.SpaceAfter = Unit.FromPoint(4);
    }

    private static void AddInfoRow(Table table, string leftLabel, string leftValue, string rightLabel, string rightValue)
    {
        var row = table.AddRow();
        row.TopPadding = Unit.FromCentimeter(0.08);
        row.BottomPadding = Unit.FromCentimeter(0.08);
        row.Cells[0].Shading.Color = TealSoft;
        row.Cells[2].Shading.Color = TealSoft;
        SetLabel(row.Cells[0], leftLabel);
        SetValue(row.Cells[1], leftValue);
        SetLabel(row.Cells[2], rightLabel);
        SetValue(row.Cells[3], rightValue);
    }

    private static void AddSectionBlock(Section section, string title, string body)
    {
        var heading = section.AddParagraph(title);
        heading.Style = "SectionHeading";
        heading.Format.KeepWithNext = true;

        var table = section.AddTable();
        table.Borders.Width = Unit.FromPoint(0.45);
        table.Borders.Color = Border;
        table.AddColumn(Unit.FromCentimeter(16.1));

        var row = table.AddRow();
        row.TopPadding = Unit.FromCentimeter(0.13);
        row.BottomPadding = Unit.FromCentimeter(0.13);
        row.Cells[0].Shading.Color = Colors.White;

        var paragraph = row.Cells[0].AddParagraph();
        paragraph.Format.Font.Size = 9;
        paragraph.Format.LineSpacingRule = LineSpacingRule.Multiple;
        paragraph.Format.LineSpacing = 1.12;
        AddMultilineText(paragraph, string.IsNullOrWhiteSpace(body) ? "-" : body.Trim());
    }

    private static void AddSignatureBlock(Section section, ServiceReport report)
    {
        var title = section.AddParagraph("Onay Alanları");
        title.Style = "SectionHeading";
        title.Format.SpaceBefore = Unit.FromPoint(12);
        title.Format.KeepWithNext = true;

        var table = section.AddTable();
        table.Borders.Width = Unit.FromPoint(0.45);
        table.Borders.Color = Border;
        table.AddColumn(Unit.FromCentimeter(7.85));
        table.AddColumn(Unit.FromCentimeter(0.4));
        table.AddColumn(Unit.FromCentimeter(7.85));

        var row = table.AddRow();
        row.Height = Unit.FromCentimeter(2.15);
        row.TopPadding = Unit.FromCentimeter(0.14);
        row.BottomPadding = Unit.FromCentimeter(0.14);

        AddSignatureCell(row.Cells[0], "Teknisyen", report.ApprovedAt is null ? "Ad / imza / tarih" : $"Onay tarihi: {FormatDate(report.ApprovedAt)}");
        row.Cells[1].Borders.Visible = false;
        AddSignatureCell(row.Cells[2], "Operasyon / Müşteri Onayı", "Ad / imza / tarih");
    }

    private static IReadOnlyDictionary<string, string> ParseSections(string reportText)
    {
        var result = new Dictionary<string, StringBuilder>();
        string? currentHeading = null;

        foreach (var rawLine in reportText.Replace("\r\n", "\n").Replace('\r', '\n').Split('\n'))
        {
            var line = rawLine.TrimEnd();
            var heading = MatchHeading(line);
            if (heading is not null)
            {
                currentHeading = heading;
                result.TryAdd(currentHeading, new StringBuilder());
                continue;
            }

            if (currentHeading is null)
            {
                continue;
            }

            result[currentHeading].AppendLine(line);
        }

        if (result.Count == 0)
        {
            result["Rapor Metni"] = new StringBuilder(reportText);
        }

        return result
            .Select(x => new KeyValuePair<string, string>(x.Key, x.Value.ToString().Trim()))
            .Where(x => !string.IsNullOrWhiteSpace(x.Value))
            .ToDictionary(x => x.Key, x => x.Value);
    }

    private static string? MatchHeading(string line)
    {
        var normalized = NormalizeHeading(line.Trim().TrimEnd(':'));
        return HeadingMap.TryGetValue(normalized, out var heading) ? heading : null;
    }

    private static string NormalizeHeading(string value)
    {
        var normalized = value.ToLowerInvariant()
            .Replace('ı', 'i')
            .Replace('ğ', 'g')
            .Replace('ü', 'u')
            .Replace('ş', 's')
            .Replace('ö', 'o')
            .Replace('ç', 'c')
            .Normalize(NormalizationForm.FormD);

        var builder = new StringBuilder(normalized.Length);
        foreach (var character in normalized)
        {
            if (CharUnicodeInfo.GetUnicodeCategory(character) != UnicodeCategory.NonSpacingMark)
            {
                builder.Append(character);
            }
        }

        return builder.ToString().Normalize(NormalizationForm.FormC);
    }

    private static void SetLabel(Cell cell, string text)
    {
        var paragraph = cell.AddParagraph(text);
        paragraph.Format.Font.Bold = true;
        paragraph.Format.Font.Color = Teal;
        paragraph.Format.Font.Size = 8;
    }

    private static void SetValue(Cell cell, string text)
    {
        var paragraph = cell.AddParagraph(string.IsNullOrWhiteSpace(text) ? "-" : text);
        paragraph.Format.Font.Color = Ink;
        paragraph.Format.Font.Size = 8.2;
    }

    private static void AddSignatureCell(Cell cell, string title, string hint)
    {
        cell.Shading.Color = Surface;
        var header = cell.AddParagraph(title);
        header.Format.Font.Bold = true;
        header.Format.Font.Color = Teal;
        header.Format.SpaceAfter = Unit.FromPoint(18);

        var line = cell.AddParagraph("________________________________");
        line.Format.Font.Color = Muted;
        line.Format.SpaceAfter = Unit.FromPoint(2);

        var note = cell.AddParagraph(hint);
        note.Style = "SmallMuted";
    }

    private static void AddMultilineText(Paragraph paragraph, string text)
    {
        var lines = text.Split('\n');
        for (var index = 0; index < lines.Length; index++)
        {
            if (index > 0)
            {
                paragraph.AddLineBreak();
            }

            paragraph.AddText(lines[index]);
        }
    }

    private static string FormatDate(DateTimeOffset? value)
    {
        return value is null ? "-" : value.Value.ToLocalTime().ToString("dd.MM.yyyy HH:mm", CultureInfo.GetCultureInfo("tr-TR"));
    }

    private static void EnsureFontResolver()
    {
        if (_fontResolverRegistered)
        {
            return;
        }

        lock (FontRegistrationLock)
        {
            if (_fontResolverRegistered)
            {
                return;
            }

            if (GlobalFontSettings.FontResolver is null)
            {
                GlobalFontSettings.FontResolver = new EmbeddedNotoSansFontResolver();
            }

            _fontResolverRegistered = true;
        }
    }

    private sealed class EmbeddedNotoSansFontResolver : IFontResolver
    {
        private const string RegularFaceName = "ServisPilot#NotoSansRegular";
        private const string BoldFaceName = "ServisPilot#NotoSansBold";
        private static readonly Dictionary<string, byte[]> FontCache = new(StringComparer.OrdinalIgnoreCase);

        public FontResolverInfo ResolveTypeface(string familyName, bool isBold, bool isItalic)
        {
            return new FontResolverInfo(isBold ? BoldFaceName : RegularFaceName);
        }

        public byte[]? GetFont(string faceName)
        {
            var fileName = string.Equals(faceName, BoldFaceName, StringComparison.OrdinalIgnoreCase)
                ? "NotoSans-Bold.ttf"
                : "NotoSans-Regular.ttf";

            if (FontCache.TryGetValue(fileName, out var cached))
            {
                return cached;
            }

            var assembly = Assembly.GetExecutingAssembly();
            var resourceName = assembly
                .GetManifestResourceNames()
                .Single(name => name.EndsWith(fileName, StringComparison.OrdinalIgnoreCase));

            using var stream = assembly.GetManifestResourceStream(resourceName)
                ?? throw new InvalidOperationException($"Embedded font resource '{resourceName}' could not be loaded.");
            using var memory = new MemoryStream();
            stream.CopyTo(memory);
            var bytes = memory.ToArray();
            FontCache[fileName] = bytes;
            return bytes;
        }
    }
}
