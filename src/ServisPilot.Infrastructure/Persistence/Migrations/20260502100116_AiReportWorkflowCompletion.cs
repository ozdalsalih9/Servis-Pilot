using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace ServisPilot.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AiReportWorkflowCompletion : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<DateTimeOffset>(
                name: "ApprovedAt",
                table: "service_reports",
                type: "timestamp with time zone",
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "ApprovedByUserId",
                table: "service_reports",
                type: "uuid",
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "GeneratedByUserId",
                table: "service_reports",
                type: "uuid",
                nullable: false,
                defaultValue: new Guid("00000000-0000-0000-0000-000000000000"));

            migrationBuilder.AddColumn<Guid>(
                name: "SourceExtractionId",
                table: "service_reports",
                type: "uuid",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Status",
                table: "service_reports",
                type: "character varying(50)",
                maxLength: 50,
                nullable: false,
                defaultValue: "draft");

            migrationBuilder.AddColumn<Guid>(
                name: "CreatedByUserId",
                table: "audio_transcripts",
                type: "uuid",
                nullable: false,
                defaultValue: new Guid("00000000-0000-0000-0000-000000000000"));

            migrationBuilder.AddColumn<string>(
                name: "ErrorMessage",
                table: "audio_transcripts",
                type: "character varying(500)",
                maxLength: 500,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Status",
                table: "audio_transcripts",
                type: "character varying(50)",
                maxLength: 50,
                nullable: false,
                defaultValue: "provider_unavailable");

            migrationBuilder.AddColumn<Guid>(
                name: "WorkOrderId",
                table: "audio_transcripts",
                type: "uuid",
                nullable: true);

            migrationBuilder.Sql(
                """
                UPDATE audio_transcripts
                SET "WorkOrderId" = media_files."WorkOrderId"
                FROM media_files
                WHERE audio_transcripts."MediaFileId" = media_files."Id";
                """);

            migrationBuilder.AlterColumn<Guid>(
                name: "WorkOrderId",
                table: "audio_transcripts",
                type: "uuid",
                nullable: false,
                oldClrType: typeof(Guid),
                oldType: "uuid",
                oldNullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_service_reports_SourceExtractionId",
                table: "service_reports",
                column: "SourceExtractionId");

            migrationBuilder.CreateIndex(
                name: "IX_audio_transcripts_WorkOrderId",
                table: "audio_transcripts",
                column: "WorkOrderId");

            migrationBuilder.AddForeignKey(
                name: "FK_audio_transcripts_work_orders_WorkOrderId",
                table: "audio_transcripts",
                column: "WorkOrderId",
                principalTable: "work_orders",
                principalColumn: "Id",
                onDelete: ReferentialAction.Cascade);

            migrationBuilder.AddForeignKey(
                name: "FK_service_reports_ai_extractions_SourceExtractionId",
                table: "service_reports",
                column: "SourceExtractionId",
                principalTable: "ai_extractions",
                principalColumn: "Id",
                onDelete: ReferentialAction.SetNull);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_audio_transcripts_work_orders_WorkOrderId",
                table: "audio_transcripts");

            migrationBuilder.DropForeignKey(
                name: "FK_service_reports_ai_extractions_SourceExtractionId",
                table: "service_reports");

            migrationBuilder.DropIndex(
                name: "IX_service_reports_SourceExtractionId",
                table: "service_reports");

            migrationBuilder.DropIndex(
                name: "IX_audio_transcripts_WorkOrderId",
                table: "audio_transcripts");

            migrationBuilder.DropColumn(
                name: "ApprovedAt",
                table: "service_reports");

            migrationBuilder.DropColumn(
                name: "ApprovedByUserId",
                table: "service_reports");

            migrationBuilder.DropColumn(
                name: "GeneratedByUserId",
                table: "service_reports");

            migrationBuilder.DropColumn(
                name: "SourceExtractionId",
                table: "service_reports");

            migrationBuilder.DropColumn(
                name: "Status",
                table: "service_reports");

            migrationBuilder.DropColumn(
                name: "CreatedByUserId",
                table: "audio_transcripts");

            migrationBuilder.DropColumn(
                name: "ErrorMessage",
                table: "audio_transcripts");

            migrationBuilder.DropColumn(
                name: "Status",
                table: "audio_transcripts");

            migrationBuilder.DropColumn(
                name: "WorkOrderId",
                table: "audio_transcripts");
        }
    }
}
