using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace ServisPilot.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class OperationalWorkflowCompletion : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameColumn(
                name: "FileUrl",
                table: "media_files",
                newName: "StoragePath");

            migrationBuilder.AddColumn<string>(
                name: "ContentType",
                table: "media_files",
                type: "character varying(150)",
                maxLength: 150,
                nullable: false,
                defaultValue: "");

            migrationBuilder.AddColumn<long>(
                name: "SizeBytes",
                table: "media_files",
                type: "bigint",
                nullable: false,
                defaultValue: 0L);

            migrationBuilder.AddColumn<string>(
                name: "StoredFileName",
                table: "media_files",
                type: "character varying(255)",
                maxLength: 255,
                nullable: false,
                defaultValue: "");

            migrationBuilder.CreateTable(
                name: "work_order_notes",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    WorkOrderId = table.Column<Guid>(type: "uuid", nullable: false),
                    CreatedByUserId = table.Column<Guid>(type: "uuid", nullable: false),
                    Note = table.Column<string>(type: "character varying(4000)", maxLength: 4000, nullable: false),
                    CreatedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false),
                    UpdatedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_work_order_notes", x => x.Id);
                    table.ForeignKey(
                        name: "FK_work_order_notes_users_CreatedByUserId",
                        column: x => x.CreatedByUserId,
                        principalTable: "users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_work_order_notes_work_orders_WorkOrderId",
                        column: x => x.WorkOrderId,
                        principalTable: "work_orders",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_work_order_notes_CreatedByUserId",
                table: "work_order_notes",
                column: "CreatedByUserId");

            migrationBuilder.CreateIndex(
                name: "IX_work_order_notes_WorkOrderId",
                table: "work_order_notes",
                column: "WorkOrderId");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "work_order_notes");

            migrationBuilder.DropColumn(
                name: "ContentType",
                table: "media_files");

            migrationBuilder.DropColumn(
                name: "SizeBytes",
                table: "media_files");

            migrationBuilder.DropColumn(
                name: "StoredFileName",
                table: "media_files");

            migrationBuilder.RenameColumn(
                name: "StoragePath",
                table: "media_files",
                newName: "FileUrl");
        }
    }
}
