/**
 * SportsDataIO style implementation of NflStatsProvider. Translates provider JSON rows into neutral DTOs.
 */
public with sharing class SportsDataProvider implements NflStatsProvider {
    private final NflStatsApiClient client;

    /** Creates a provider with the default API client. */
    public SportsDataProvider() {
        this(new NflStatsApiClient());
    }

    /**
     * @param client API client, injectable for tests
     */
    public SportsDataProvider(NflStatsApiClient client) {
        this.client = client;
    }

    public List<NflStatsDTO.TeamDTO> getTeams() {
        List<NflStatsDTO.TeamDTO> teams = new List<NflStatsDTO.TeamDTO>();
        for (Map<String, Object> row : client.getArray('/scores/json/Teams')) {
            NflStatsDTO.TeamDTO team = new NflStatsDTO.TeamDTO();
            team.teamCode = asString(row.get('Key'));
            team.name = asString(row.get('Name'));
            team.city = asString(row.get('City'));
            team.conference = asString(row.get('Conference'));
            team.division = asString(row.get('Division'));
            teams.add(team);
        }
        return teams;
    }

    public List<NflStatsDTO.PlayerDTO> getPlayers() {
        List<NflStatsDTO.PlayerDTO> players = new List<NflStatsDTO.PlayerDTO>();
        for (Map<String, Object> row : client.getArray('/scores/json/Players')) {
            NflStatsDTO.PlayerDTO player = new NflStatsDTO.PlayerDTO();
            player.playerId = asString(row.get('PlayerID'));
            player.name = asString(row.get('Name'));
            player.teamCode = asString(row.get('Team'));
            player.position = asString(row.get('Position'));
            player.status = asString(row.get('Status'));
            player.jerseyNumber = asInteger(row.get('Number'));
            players.add(player);
        }
        return players;
    }

    public List<NflStatsDTO.GameDTO> getGames(Integer season) {
        requireSeason(season);
        List<NflStatsDTO.GameDTO> games = new List<NflStatsDTO.GameDTO>();
        for (Map<String, Object> row : client.getArray('/scores/json/Schedules/' + season)) {
            NflStatsDTO.GameDTO game = new NflStatsDTO.GameDTO();
            game.gameId = asString(row.get('GameKey'));
            game.season = asInteger(row.get('Season'));
            game.week = asInteger(row.get('Week'));
            game.gameDate = asDatetime(row.get('Date'));
            game.homeTeam = asString(row.get('HomeTeam'));
            game.awayTeam = asString(row.get('AwayTeam'));
            game.homeScore = asInteger(row.get('HomeScore'));
            game.awayScore = asInteger(row.get('AwayScore'));
            game.status = asString(row.get('Status'));
            games.add(game);
        }
        return games;
    }

    public List<NflStatsDTO.PlayerGameStatDTO> getPlayerGameStats(Integer season, Integer week) {
        requireSeason(season);
        if (week == null || week < 1) {
            throw new NflStatsException('A valid week is required.');
        }
        List<NflStatsDTO.PlayerGameStatDTO> stats = new List<NflStatsDTO.PlayerGameStatDTO>();
        for (Map<String, Object> row : client.getArray('/stats/json/PlayerGameStatsByWeek/' + season + '/' + week)) {
            NflStatsDTO.PlayerGameStatDTO stat = new NflStatsDTO.PlayerGameStatDTO();
            stat.playerId = asString(row.get('PlayerID'));
            stat.gameId = asString(row.get('GameKey'));
            stat.passingAttempts = asDecimal(row.get('PassingAttempts'));
            stat.passingCompletions = asDecimal(row.get('PassingCompletions'));
            stat.passingYards = asDecimal(row.get('PassingYards'));
            stat.passingTouchdowns = asDecimal(row.get('PassingTouchdowns'));
            stat.interceptionsThrown = asDecimal(row.get('PassingInterceptions'));
            stat.rushingAttempts = asDecimal(row.get('RushingAttempts'));
            stat.rushingYards = asDecimal(row.get('RushingYards'));
            stat.rushingTouchdowns = asDecimal(row.get('RushingTouchdowns'));
            stat.targets = asDecimal(row.get('ReceivingTargets'));
            stat.receptions = asDecimal(row.get('Receptions'));
            stat.receivingYards = asDecimal(row.get('ReceivingYards'));
            stat.receivingTouchdowns = asDecimal(row.get('ReceivingTouchdowns'));
            stat.sacks = asDecimal(row.get('Sacks'));
            stat.tackles = asDecimal(row.get('SoloTackles'));
            stat.defensiveInterceptions = asDecimal(row.get('Interceptions'));
            stat.fieldGoalsMade = asDecimal(row.get('FieldGoalsMade'));
            stats.add(stat);
        }
        return stats;
    }

    private static void requireSeason(Integer season) {
        if (season == null) {
            throw new NflStatsException('A season is required.');
        }
    }

    private static String asString(Object value) {
        return value == null ? null : String.valueOf(value);
    }

    private static Decimal asDecimal(Object value) {
        if (value == null) {
            return null;
        }
        try {
            return Decimal.valueOf(String.valueOf(value));
        } catch (TypeException e) {
            throw new NflStatsException('Provider returned a non numeric value: ' + value, e);
        }
    }

    private static Integer asInteger(Object value) {
        Decimal parsed = asDecimal(value);
        return parsed == null ? null : parsed.intValue();
    }

    private static Datetime asDatetime(Object value) {
        if (value == null) {
            return null;
        }
        try {
            return (Datetime) JSON.deserialize('"' + String.valueOf(value) + '"', Datetime.class);
        } catch (JSONException e) {
            throw new NflStatsException('Provider returned an invalid date: ' + value, e);
        }
    }
}