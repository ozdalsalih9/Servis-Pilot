using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using ServisPilot.Domain.Entities;

namespace ServisPilot.Infrastructure.Persistence.Configurations;

internal sealed class AudioTranscriptConfiguration : IEntityTypeConfiguration<AudioTranscript>
{
    public void Configure(EntityTypeBuilder<AudioTranscript> builder)
    {
        builder.ToTable("audio_transcripts");
        builder.HasKey(x => x.Id);
        builder.Property(x => x.TranscriptText).HasColumnType("text").IsRequired();
        builder.Property(x => x.Language).HasMaxLength(20).IsRequired();
        builder.Property(x => x.Status).HasMaxLength(50).IsRequired();
        builder.Property(x => x.ErrorMessage).HasMaxLength(500);
        builder.HasOne<WorkOrder>()
            .WithMany()
            .HasForeignKey(x => x.WorkOrderId)
            .OnDelete(DeleteBehavior.Cascade);
        builder.HasOne<MediaFile>()
            .WithMany()
            .HasForeignKey(x => x.MediaFileId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
