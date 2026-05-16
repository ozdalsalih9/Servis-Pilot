using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using ServisPilot.Domain.Entities;

namespace ServisPilot.Infrastructure.Persistence.Configurations;

internal sealed class AssetConfiguration : IEntityTypeConfiguration<Asset>
{
    public void Configure(EntityTypeBuilder<Asset> builder)
    {
        builder.ToTable("assets");
        builder.HasKey(x => x.Id);
        builder.Property(x => x.AssetType).HasMaxLength(100).IsRequired();
        builder.Property(x => x.Brand).HasMaxLength(120).IsRequired();
        builder.Property(x => x.Model).HasMaxLength(120).IsRequired();
        builder.Property(x => x.SerialNumber).HasMaxLength(120);
        builder.Property(x => x.AssetTag).HasMaxLength(120);
        builder.Property(x => x.Notes).HasMaxLength(1000);
        builder.HasOne<Location>()
            .WithMany()
            .HasForeignKey(x => x.LocationId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
