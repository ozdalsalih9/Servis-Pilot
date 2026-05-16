using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using ServisPilot.Domain.Entities;

namespace ServisPilot.Infrastructure.Persistence.Configurations;

internal sealed class AiExtractionConfiguration : IEntityTypeConfiguration<AiExtraction>
{
    public void Configure(EntityTypeBuilder<AiExtraction> builder)
    {
        builder.ToTable("ai_extractions");
        builder.HasKey(x => x.Id);
        builder.Property(x => x.ExtractedIssueType).HasMaxLength(120).IsRequired();
        builder.Property(x => x.ExtractedPriority).HasMaxLength(50).IsRequired();
        builder.Property(x => x.ExtractedLocationText).HasMaxLength(300).IsRequired();
        builder.Property(x => x.ExtractedAssetText).HasMaxLength(200).IsRequired();
        builder.Property(x => x.ExtractedSerialNumber).HasMaxLength(120);
        builder.Property(x => x.ExtractedRequiredParts).HasColumnType("text");
        builder.Property(x => x.ExtractedFollowUpActions).HasColumnType("text");
        builder.Property(x => x.SummaryText).HasColumnType("text");
        builder.Property(x => x.RawJson).HasColumnType("text");
        builder.HasOne<WorkOrder>()
            .WithMany()
            .HasForeignKey(x => x.WorkOrderId)
            .OnDelete(DeleteBehavior.Cascade);
        builder.HasOne<AudioTranscript>()
            .WithMany()
            .HasForeignKey(x => x.SourceTranscriptId)
            .OnDelete(DeleteBehavior.SetNull);
    }
}
