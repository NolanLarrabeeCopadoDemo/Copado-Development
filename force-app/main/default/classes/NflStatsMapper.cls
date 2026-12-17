/**
 * Maps provider neutral DTOs to NFL SObjects. Relationships are expressed through external ID
 * references so records can be upserted without querying for Salesforce IDs.
 */
public with sharing class NflStatsMapper {
    private static final Set<String> POSITIONS = new Set<String>{ 'QB', 'RB', 'WR', 'TE', 'K', 'DEF', 'OL', 'DL', 'LB', 'DB' };
    private static final Set<String> CONFERENCES = new Set<String>{ 'AFC', 'NFC' };
    private static final Set<String> DIVISIONS = new Set<String>{ 'East', 'North', 'South', 'West' };
    private static final String PLAYER_ACTIVE = 'Active';
    private static final String PLAYER_INJURED = 'Injured';
    private static final String PLAYER_RETIRED = 'Retired';
    private static final String PLAYER_PRACTICE_SQUAD = 'Practice Squad';
    private static final String GAME_SCHEDULED = 'Scheduled';
    private static final String GAME_IN_PROGRESS = 'In Progress';
    private static final String GAME_FINAL = 'Final';

    /**
     * @param dtos Team DTOs
     * @return team records, skipping rows without a team code
     */
    public static List<NFL_Team__c> toTeams(List<NflStatsDTO.TeamDTO> dtos) {
        List<NFL_Team__c> teams = new List<NFL_Team__c>();
        if (dtos == null) {
            return teams;
        }
        for (NflStatsDTO.TeamDTO dto : dtos) {
            if (String.isBlank(dto.teamCode)) {
                continue;
            }
            teams.add(
                new NFL_Team__c(
                    Team_Code__c = dto.teamCode,
                    Name = String.isBlank(dto.name) ? dto.teamCode : dto.name.left(80),
                    City__c = dto.city,
                    Conference__c = CONFERENCES.contains(dto.conference) ? dto.conference : null,
                    Division__c = DIVISIONS.contains(dto.division) ? dto.division : null
                )
            );
        }
        return teams;
    }

    /**
     * @param dtos Player DTOs
     * @return player records, skipping rows without a player ID
     */
    public static List<NFL_Player__c> toPlayers(List<NflStatsDTO.PlayerDTO> dtos) {
        List<NFL_Player__c> players = new List<NFL_Player__c>();
        if (dtos == null) {
            return players;
        }
        for (NflStatsDTO.PlayerDTO dto : dtos) {
            if (String.isBlank(dto.playerId)) {
                continue;
            }
            NFL_Player__c player = new NFL_Player__c(
                Player_Id__c = dto.playerId,
                Name = String.isBlank(dto.name) ? dto.playerId : dto.name.left(80),
                Position__c = POSITIONS.contains(dto.position) ? dto.position : null,
                Status__c = mapPlayerStatus(dto.status),
                Jersey_Number__c = dto.jerseyNumber
            );
            if (!String.isBlank(dto.teamCode)) {
                player.Team__r = new NFL_Team__c(Team_Code__c = dto.teamCode);
            }
            players.add(player);
        }
        return players;
    }

    /**
     * @param dtos Game DTOs
     * @return game records, skipping rows without a game ID
     */
    public static List<NFL_Game__c> toGames(List<NflStatsDTO.GameDTO> dtos) {
        List<NFL_Game__c> games = new List<NFL_Game__c>();
        if (dtos == null) {
            return games;
        }
        for (NflStatsDTO.GameDTO dto : dtos) {
            if (String.isBlank(dto.gameId)) {
                continue;
            }
            NFL_Game__c game = new NFL_Game__c(
                Game_Id__c = dto.gameId,
                Name = (dto.awayTeam + ' at ' + dto.homeTeam + ' ' + dto.gameId).left(80),
                Season__c = dto.season,
                Week__c = dto.week,
                Game_Date__c = dto.gameDate,
                Home_Score__c = dto.homeScore,
                Away_Score__c = dto.awayScore,
                Status__c = mapGameStatus(dto.status)
            );
            if (!String.isBlank(dto.homeTeam)) {
                game.Home_Team__r = new NFL_Team__c(Team_Code__c = dto.homeTeam);
            }
            if (!String.isBlank(dto.awayTeam)) {
                game.Away_Team__r = new NFL_Team__c(Team_Code__c = dto.awayTeam);
            }
            games.add(game);
        }
        return games;
    }

    /**
     * @param dtos Player game stat DTOs
     * @return stat records keyed by player and game, skipping rows missing either ID
     */
    public static List<NFL_Player_Game_Stat__c> toPlayerGameStats(List<NflStatsDTO.PlayerGameStatDTO> dtos) {
        List<NFL_Player_Game_Stat__c> stats = new List<NFL_Player_Game_Stat__c>();
        if (dtos == null) {
            return stats;
        }
        for (NflStatsDTO.PlayerGameStatDTO dto : dtos) {
            if (String.isBlank(dto.playerId) || String.isBlank(dto.gameId)) {
                continue;
            }
            stats.add(
                new NFL_Player_Game_Stat__c(
                    Player_Game_Key__c = (dto.playerId + '_' + dto.gameId).left(50),
                    Player__r = new NFL_Player__c(Player_Id__c = dto.playerId),
                    Game__r = new NFL_Game__c(Game_Id__c = dto.gameId),
                    Passing_Attempts__c = dto.passingAttempts,
                    Passing_Completions__c = dto.passingCompletions,
                    Passing_Yards__c = dto.passingYards,
                    Passing_TDs__c = dto.passingTouchdowns,
                    Interceptions_Thrown__c = dto.interceptionsThrown,
                    Rushing_Attempts__c = dto.rushingAttempts,
                    Rushing_Yards__c = dto.rushingYards,
                    Rushing_TDs__c = dto.rushingTouchdowns,
                    Targets__c = dto.targets,
                    Receptions__c = dto.receptions,
                    Receiving_Yards__c = dto.receivingYards,
                    Receiving_TDs__c = dto.receivingTouchdowns,
                    Sacks__c = dto.sacks,
                    Tackles__c = dto.tackles,
                    Defensive_Interceptions__c = dto.defensiveInterceptions,
                    Field_Goals_Made__c = dto.fieldGoalsMade
                )
            );
        }
        return stats;
    }

    private static String mapPlayerStatus(String providerStatus) {
        if (providerStatus == null) {
            return PLAYER_ACTIVE;
        }
        String normalized = providerStatus.toLowerCase();
        if (normalized.contains('injur')) {
            return PLAYER_INJURED;
        }
        if (normalized.contains('retire')) {
            return PLAYER_RETIRED;
        }
        if (normalized.contains('practice')) {
            return PLAYER_PRACTICE_SQUAD;
        }
        return PLAYER_ACTIVE;
    }

    private static String mapGameStatus(String providerStatus) {
        if (providerStatus == null) {
            return GAME_SCHEDULED;
        }
        String normalized = providerStatus.replace(' ', '').toLowerCase();
        if (normalized.startsWith('final') || normalized.startsWith('f/')) {
            return GAME_FINAL;
        }
        if (normalized == 'inprogress') {
            return GAME_IN_PROGRESS;
        }
        return GAME_SCHEDULED;
    }
}