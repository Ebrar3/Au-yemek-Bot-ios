using AuBot.Api.Dtos;
using AuBot.Api.Models;
using AuBot.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace AuBot.Api.Controllers;

/// <summary>
/// Seçenek / buton tabanlı etkileşimli sohbet botu Web API uç noktaları (7. Hafta Görevi).
/// </summary>
[ApiController]
[Route("api/[controller]")]
[Produces("application/json")]
public class BotController : ControllerBase
{
    private readonly BotServisi _botServisi;

    public BotController(BotServisi botServisi)
    {
        _botServisi = botServisi;
    }

    // GET: api/bot/adim?secenek=bugun_ogle&tarih=2026-11-24&ogun=1
    /// <summary>
    /// Seçilen bot adımına göre (bugun_ogle, ogle, aksam, vejetaryen, ertesi_gun_ogle,
    /// onceki_gun_ogle, puanlama, yardim) menü mesajını, yemek listesini ve sıradaki seçenek butonlarını döndürür.
    /// </summary>
    [HttpGet("adim")]
    [AllowAnonymous]
    [ProducesResponseType(typeof(BotAdimYanitDto), StatusCodes.Status200OK)]
    public async Task<ActionResult<BotAdimYanitDto>> GetBotAdim(
        [FromQuery] string secenek = "bugun_ogle",
        [FromQuery] DateOnly? tarih = null,
        [FromQuery] OgunTuru? ogun = null,
        CancellationToken ct = default)
    {
        var yanit = await _botServisi.AdimGetirAsync(secenek, tarih, ogun, ct);
        return Ok(yanit);
    }

    // GET: api/bot/secenekler
    /// <summary>
    /// Botun desteklediği tüm seçenek kodlarını ve açıklamalarını listeler.
    /// </summary>
    [HttpGet("secenekler")]
    [AllowAnonymous]
    [ProducesResponseType(typeof(IEnumerable<BotSecenekBilgiDto>), StatusCodes.Status200OK)]
    public ActionResult<IEnumerable<BotSecenekBilgiDto>> GetSecenekler()
    {
        return Ok(BotServisi.DesteklenenSecenekler());
    }
}
