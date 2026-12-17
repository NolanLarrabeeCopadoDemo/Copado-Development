/**
 * Contract for an NFL statistics data provider. Implement this interface to swap vendors.
 */
public interface NflStatsProvider {
    /**
     * @return all NFL teams known to the provider
     */
    List<NflStatsDTO.TeamDTO> getTeams();

    /**
     * @return all players known to the provider
     */
    List<NflStatsDTO.PlayerDTO> getPlayers();

    /**
     * @param season Season year, for example 2025
     * @return all games scheduled or played in the season
     */
    List<NflStatsDTO.GameDTO> getGames(Integer season);

    /**
     * @param season Season year
     * @param week Week number within the season
     * @return per-game player statistics for the given week
     */
    List<NflStatsDTO.PlayerGameStatDTO> getPlayerGameStats(Integer season, Integer week);
}