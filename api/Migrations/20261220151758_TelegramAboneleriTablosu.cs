using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace AuBot.Api.Migrations
{
    /// <inheritdoc />
    public partial class TelegramAboneleriTablosu : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "TelegramAboneleri",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    ChatId = table.Column<long>(type: "bigint", nullable: false),
                    TelegramKullaniciAdi = table.Column<string>(type: "nvarchar(120)", maxLength: 120, nullable: true),
                    KullaniciId = table.Column<string>(type: "nvarchar(450)", nullable: true),
                    SeciliTarih = table.Column<DateOnly>(type: "date", nullable: true),
                    SeciliOgun = table.Column<int>(type: "int", nullable: false),
                    BildirimSaati = table.Column<TimeOnly>(type: "time", nullable: true),
                    Aktif = table.Column<bool>(type: "bit", nullable: false),
                    SonEtkilesimTarihi = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_TelegramAboneleri", x => x.Id);
                    table.ForeignKey(
                        name: "FK_TelegramAboneleri_AspNetUsers_KullaniciId",
                        column: x => x.KullaniciId,
                        principalTable: "AspNetUsers",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.SetNull);
                });

            migrationBuilder.CreateIndex(
                name: "IX_TelegramAboneleri_ChatId",
                table: "TelegramAboneleri",
                column: "ChatId",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_TelegramAboneleri_KullaniciId",
                table: "TelegramAboneleri",
                column: "KullaniciId");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "TelegramAboneleri");
        }
    }
}
