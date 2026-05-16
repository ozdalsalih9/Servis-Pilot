using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using ServisPilot.Domain.Entities;

namespace ServisPilot.Infrastructure.Persistence.Configurations;

internal sealed class ServiceReportConfiguration : IEntityTypeConfiguration<ServiceReport>
{
    public void Configure(EntityTypeBuilder<ServiceReport> builder)
    {
        builder.ToTable("service_reports");
        builder.HasKey(x => x.Id);
        builder.Property(x => x.ReportText).HasColumnType("text").IsRequired();
        builder.Property(x => x.PdfUrl).HasMaxLength(500);
        builder.Property(x => x.Status).HasMaxLength(50).IsRequired();
        builder.HasOne<WorkOrder>()
            .WithMany()
            .HasForeignKey(x => x.WorkOrderId)
            .OnDelete(DeleteBehavior.Cascade);
        builder.HasOne<AiExtraction>()
            .WithMany()
            .HasForeignKey(x => x.SourceExtractionId)
            .OnDelete(DeleteBehavior.SetNull);
    }
}
