/**
 * Tests for the NFL provider integration: API client retries, provider parsing, mapper and config.
 */
@IsTest
private class NflStatsIntegrationTest {
    private static final Integer BULK_COUNT = 251;

    // ---- API client ----

    @IsTest
    static void shouldReturnRows_WhenResponseIsSuccessful() {
        NflStatsTestDataFactory.QueuedMock mock = new NflStatsTestDataFactory.QueuedMock().add(200, NflStatsTestDataFactory.teamsJson());
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        List<Map<String, Object>> rows = new NflStatsApiClient().getArray('/scores/json/Teams');
        Test.stopTest();

        Assert.areEqual(2, rows.size(), 'Both teams should be returned');
        Assert.areEqual(1, mock.callCount, 'A successful call should not retry');
        Assert.areEqual('callout:NFL_Stats_API/scores/json/Teams', mock.lastEndpoint, 'The Named Credential should be used');
    }

    @IsTest
    static void shouldRetryAndSucceed_WhenFirstResponseIs429() {
        NflStatsTestDataFactory.QueuedMock mock = new NflStatsTestDataFactory.QueuedMock()
            .add(429, '{"message":"slow down"}')
            .add(200, NflStatsTestDataFactory.teamsJson());
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        List<Map<String, Object>> rows = new NflStatsApiClient().getArray('/scores/json/Teams');
        Test.stopTest();

        Assert.areEqual(2, rows.size(), 'Rows should be returned after the retry');
        Assert.areEqual(2, mock.callCount, 'One retry should have happened');
    }

    @IsTest
    static void shouldThrow_WhenServerErrorPersists() {
        NflStatsTestDataFactory.QueuedMock mock = new NflStatsTestDataFactory.QueuedMock().add(500, 'error');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        try {
            new NflStatsApiClient().getArray('/scores/json/Teams');
            Assert.fail('Expected NflStatsException');
        } catch (NflStatsException e) {
            Assert.isTrue(e.getMessage().contains('3 attempts'), 'Message should report exhausted retries: ' + e.getMessage());
        }
        Test.stopTest();

        Assert.areEqual(NflStatsApiClient.MAX_ATTEMPTS, mock.callCount, 'All attempts should be used');
    }

    @IsTest
    static void shouldFailWithoutRetry_WhenClientErrorReturned() {
        NflStatsTestDataFactory.QueuedMock mock = new NflStatsTestDataFactory.QueuedMock().add(401, 'unauthorized');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        try {
            new NflStatsApiClient().getArray('/scores/json/Teams');
            Assert.fail('Expected NflStatsException');
        } catch (NflStatsException e) {
            Assert.isTrue(e.getMessage().contains('HTTP 401'), 'Message should include the status: ' + e.getMessage());
        }
        Test.stopTest();

        Assert.areEqual(1, mock.callCount, '4xx other than 429 must not retry');
    }

    @IsTest
    static void shouldThrow_WhenJsonIsMalformed() {
        Test.setMock(HttpCalloutMock.class, new NflStatsTestDataFactory.QueuedMock().add(200, '[{not json'));

        Test.startTest();
        try {
            new NflStatsApiClient().getArray('/scores/json/Teams');
            Assert.fail('Expected NflStatsException');
        } catch (NflStatsException e) {
            Assert.isTrue(e.getMessage().contains('malformed'), 'Message should flag malformed JSON: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldThrow_WhenPayloadIsNotAnArray() {
        Test.setMock(HttpCalloutMock.class, new NflStatsTestDataFactory.QueuedMock().add(200, '{"a":1}'));

        Test.startTest();
        try {
            new NflStatsApiClient().getArray('/scores/json/Teams');
            Assert.fail('Expected NflStatsException');
        } catch (NflStatsException e) {
            Assert.isTrue(e.getMessage().contains('JSON array'), 'Message should explain the shape: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldThrow_WhenArrayElementIsNotAnObject() {
        Test.setMock(HttpCalloutMock.class, new NflStatsTestDataFactory.QueuedMock().add(200, '[1,2]'));

        Test.startTest();
        try {
            new NflStatsApiClient().getArray('/scores/json/Teams');
            Assert.fail('Expected NflStatsException');
        } catch (NflStatsException e) {
            Assert.isTrue(e.getMessage().contains('not a JSON object'), 'Message should explain the element: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldReturnEmptyList_WhenPayloadIsEmpty() {
        Test.setMock(HttpCalloutMock.class, new NflStatsTestDataFactory.QueuedMock().add(200, ''));

        Test.startTest();
        List<Map<String, Object>> rows = new NflStatsApiClient().getArray('/scores/json/Teams');
        Test.stopTest();

        Assert.areEqual(0, rows.size(), 'An empty body should yield no rows');
    }

    @IsTest
    static void shouldThrow_WhenPathIsBlank() {
        try {
            new NflStatsApiClient().getArray(' ');
            Assert.fail('Expected NflStatsException');
        } catch (NflStatsException e) {
            Assert.isTrue(e.getMessage().contains('path is required'), 'Message should name the missing path');
        }
    }

    // ---- Provider ----

    @IsTest
    static void shouldParseTeams_WhenProviderReturnsTeams() {
        Test.setMock(HttpCalloutMock.class, new NflStatsTestDataFactory.QueuedMock().add(200, NflStatsTestDataFactory.teamsJson()));

        Test.startTest();
        List<NflStatsDTO.TeamDTO> teams = new SportsDataProvider().getTeams();
        Test.stopTest();

        Assert.areEqual(2, teams.size(), 'Two teams expected');
        Assert.areEqual('KC', teams[0].teamCode, 'Team code should map from Key');
        Assert.areEqual('West', teams[0].division, 'Division should map');
    }

    @IsTest
    static void shouldParsePlayers_WhenProviderReturnsPlayers() {
        Test.setMock(HttpCalloutMock.class, new NflStatsTestDataFactory.QueuedMock().add(200, NflStatsTestDataFactory.playersJson()));

        Test.startTest();
        List<NflStatsDTO.PlayerDTO> players = new SportsDataProvider().getPlayers();
        Test.stopTest();

        Assert.areEqual(1, players.size(), 'One player expected');
        Assert.areEqual('17919', players[0].playerId, 'Numeric IDs should become strings');
        Assert.areEqual(15, players[0].jerseyNumber, 'Jersey number should parse');
    }

    @IsTest
    static void shouldParseGames_WhenProviderReturnsGames() {
        NflStatsTestDataFactory.QueuedMock mock = new NflStatsTestDataFactory.QueuedMock().add(200, NflStatsTestDataFactory.gamesJson());
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        List<NflStatsDTO.GameDTO> games = new SportsDataProvider().getGames(2025);
        Test.stopTest();

        Assert.areEqual(1, games.size(), 'One game expected');
        Assert.areEqual('202510107', games[0].gameId, 'Game key should map');
        Assert.areEqual(2025, games[0].season, 'Season should parse');
        Assert.isNotNull(games[0].gameDate, 'Date should parse');
        Assert.isNull(games[0].homeScore, 'Null scores stay null');
        Assert.isTrue(mock.lastEndpoint.endsWith('/Schedules/2025'), 'Season belongs in the path');
    }

    @IsTest
    static void shouldParseStats_WhenProviderReturnsStats() {
        NflStatsTestDataFactory.QueuedMock mock = new NflStatsTestDataFactory.QueuedMock().add(200, NflStatsTestDataFactory.statsJson());
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        List<NflStatsDTO.PlayerGameStatDTO> stats = new SportsDataProvider().getPlayerGameStats(2025, 1);
        Test.stopTest();

        Assert.areEqual(1, stats.size(), 'One stat row expected');
        Assert.areEqual(291, stats[0].passingYards, 'Decimal yards should parse');
        Assert.areEqual(1, stats[0].interceptionsThrown, 'Interceptions thrown should map from PassingInterceptions');
        Assert.isTrue(mock.lastEndpoint.endsWith('/PlayerGameStatsByWeek/2025/1'), 'Season and week belong in the path');
    }

    @IsTest
    static void shouldThrow_WhenStatValueIsNotNumeric() {
        Test.setMock(
            HttpCalloutMock.class,
            new NflStatsTestDataFactory.QueuedMock().add(200, '[{"PlayerID":1,"GameKey":"g","PassingYards":"abc"}]')
        );

        Test.startTest();
        try {
            new SportsDataProvider().getPlayerGameStats(2025, 1);
            Assert.fail('Expected NflStatsException');
        } catch (NflStatsException e) {
            Assert.isTrue(e.getMessage().contains('non numeric'), 'Message should flag the bad value: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldThrow_WhenGameDateIsInvalid() {
        Test.setMock(
            HttpCalloutMock.class,
            new NflStatsTestDataFactory.QueuedMock().add(200, '[{"GameKey":"g","Date":"not a date"}]')
        );

        Test.startTest();
        try {
            new SportsDataProvider().getGames(2025);
            Assert.fail('Expected NflStatsException');
        } catch (NflStatsException e) {
            Assert.isTrue(e.getMessage().contains('invalid date'), 'Message should flag the date: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldThrow_WhenSeasonOrWeekMissing() {
        SportsDataProvider provider = new SportsDataProvider();
        try {
            provider.getGames(null);
            Assert.fail('Expected NflStatsException for null season');
        } catch (NflStatsException e) {
            Assert.isTrue(e.getMessage().contains('season'), 'Message should mention the season');
        }
        try {
            provider.getPlayerGameStats(2025, 0);
            Assert.fail('Expected NflStatsException for invalid week');
        } catch (NflStatsException e) {
            Assert.isTrue(e.getMessage().contains('week'), 'Message should mention the week');
        }
    }

    @IsTest
    static void shouldReturnNoRecords_WhenProviderPayloadsAreEmpty() {
        Test.setMock(HttpCalloutMock.class, new NflStatsTestDataFactory.QueuedMock().add(200, '[]'));
        SportsDataProvider provider = new SportsDataProvider();

        Test.startTest();
        Integer total = provider.getTeams().size() + provider.getPlayers().size() + provider.getGames(2025).size() +
            provider.getPlayerGameStats(2025, 1).size();
        Test.stopTest();

        Assert.areEqual(0, total, 'Empty payloads should yield no DTOs');
    }

    // ---- Mapper ----

    @IsTest
    static void shouldMapTeams_WhenDtosValid() {
        List<NflStatsDTO.TeamDTO> dtos = NflStatsTestDataFactory.createTeamDtos(BULK_COUNT);

        Test.startTest();
        List<NFL_Team__c> teams = NflStatsMapper.toTeams(dtos);
        Test.stopTest();

        Assert.areEqual(BULK_COUNT, teams.size(), 'All teams should map');
        Assert.areEqual('T0', teams[0].Team_Code__c, 'External ID should map');
        Assert.areEqual('AFC', teams[0].Conference__c, 'Conference should map');
    }

    @IsTest
    static void shouldSkipAndSanitizeTeams_WhenValuesInvalid() {
        NflStatsDTO.TeamDTO noCode = new NflStatsDTO.TeamDTO();
        NflStatsDTO.TeamDTO odd = new NflStatsDTO.TeamDTO();
        odd.teamCode = 'XX';
        odd.conference = 'Other';
        odd.division = 'Middle';

        List<NFL_Team__c> teams = NflStatsMapper.toTeams(new List<NflStatsDTO.TeamDTO>{ noCode, odd });

        Assert.areEqual(1, teams.size(), 'Rows without a code are skipped');
        Assert.areEqual('XX', teams[0].Name, 'Name falls back to the code');
        Assert.isNull(teams[0].Conference__c, 'Unknown conference is dropped');
        Assert.isNull(teams[0].Division__c, 'Unknown division is dropped');
    }

    @IsTest
    static void shouldMapPlayers_WhenDtosValid() {
        List<NflStatsDTO.PlayerDTO> dtos = NflStatsTestDataFactory.createPlayerDtos(BULK_COUNT);

        List<NFL_Player__c> players = NflStatsMapper.toPlayers(dtos);

        Assert.areEqual(BULK_COUNT, players.size(), 'All players should map');
        Assert.areEqual('T0', players[0].Team__r.Team_Code__c, 'Team uses an external ID reference');
        Assert.areEqual('QB', players[0].Position__c, 'Position should map');
        Assert.areEqual('Active', players[0].Status__c, 'Status should map');
    }

    @IsTest
    static void shouldNormalizePlayerFields_WhenProviderValuesVary() {
        List<NflStatsDTO.PlayerDTO> dtos = new List<NflStatsDTO.PlayerDTO>();
        for (String status : new List<String>{ 'Injured Reserve', 'Retired', 'Practice Squad', 'Inactive', null }) {
            NflStatsDTO.PlayerDTO dto = new NflStatsDTO.PlayerDTO();
            dto.playerId = String.valueOf(dtos.size() + 1);
            dto.position = 'XYZ';
            dto.status = status;
            dtos.add(dto);
        }
        dtos.add(new NflStatsDTO.PlayerDTO());

        List<NFL_Player__c> players = NflStatsMapper.toPlayers(dtos);

        Assert.areEqual(5, players.size(), 'Row without ID is skipped');
        Assert.areEqual('Injured', players[0].Status__c, 'Injured Reserve maps to Injured');
        Assert.areEqual('Retired', players[1].Status__c, 'Retired maps');
        Assert.areEqual('Practice Squad', players[2].Status__c, 'Practice squad maps');
        Assert.areEqual('Active', players[3].Status__c, 'Unknown maps to Active');
        Assert.areEqual('Active', players[4].Status__c, 'Null maps to Active');
        Assert.isNull(players[0].Position__c, 'Unknown position is dropped');
        Assert.isNull(players[0].Team__r, 'No team reference without a code');
        Assert.areEqual('1', players[0].Name, 'Name falls back to the ID');
    }

    @IsTest
    static void shouldMapGames_WhenDtosValid() {
        List<NflStatsDTO.GameDTO> dtos = NflStatsTestDataFactory.createGameDtos(BULK_COUNT);

        List<NFL_Game__c> games = NflStatsMapper.toGames(dtos);

        Assert.areEqual(BULK_COUNT, games.size(), 'All games should map');
        Assert.areEqual('Final', games[0].Status__c, 'Final status maps');
        Assert.areEqual('T0', games[0].Home_Team__r.Team_Code__c, 'Home team reference');
        Assert.areEqual('T1', games[0].Away_Team__r.Team_Code__c, 'Away team reference');
        Assert.areEqual(21, games[0].Home_Score__c, 'Home score maps');
    }

    @IsTest
    static void shouldMapGameStatuses_WhenProviderStatusesVary() {
        List<NflStatsDTO.GameDTO> dtos = new List<NflStatsDTO.GameDTO>();
        for (String status : new List<String>{ 'InProgress', 'F/OT', 'Postponed', null }) {
            NflStatsDTO.GameDTO dto = new NflStatsDTO.GameDTO();
            dto.gameId = 'g' + dtos.size();
            dto.status = status;
            dtos.add(dto);
        }
        dtos.add(new NflStatsDTO.GameDTO());

        List<NFL_Game__c> games = NflStatsMapper.toGames(dtos);

        Assert.areEqual(4, games.size(), 'Row without ID is skipped');
        Assert.areEqual('In Progress', games[0].Status__c, 'InProgress maps');
        Assert.areEqual('Final', games[1].Status__c, 'F/OT maps to Final');
        Assert.areEqual('Scheduled', games[2].Status__c, 'Other maps to Scheduled');
        Assert.areEqual('Scheduled', games[3].Status__c, 'Null maps to Scheduled');
        Assert.isNull(games[0].Home_Team__r, 'No team reference without a code');
    }

    @IsTest
    static void shouldMapStats_WhenDtosValid() {
        List<NflStatsDTO.PlayerGameStatDTO> dtos = NflStatsTestDataFactory.createStatDtos(BULK_COUNT);
        dtos.add(new NflStatsDTO.PlayerGameStatDTO());

        List<NFL_Player_Game_Stat__c> stats = NflStatsMapper.toPlayerGameStats(dtos);

        Assert.areEqual(BULK_COUNT, stats.size(), 'Rows without keys are skipped');
        Assert.areEqual('1000_20250', stats[0].Player_Game_Key__c, 'Key combines player and game');
        Assert.areEqual('1000', stats[0].Player__r.Player_Id__c, 'Player external ID reference');
        Assert.areEqual('20250', stats[0].Game__r.Game_Id__c, 'Game external ID reference');
        Assert.areEqual(250, stats[0].Passing_Yards__c, 'Yards map');
    }

    @IsTest
    static void shouldReturnEmptyLists_WhenMapperInputIsNull() {
        Assert.areEqual(0, NflStatsMapper.toTeams(null).size(), 'Null teams');
        Assert.areEqual(0, NflStatsMapper.toPlayers(null).size(), 'Null players');
        Assert.areEqual(0, NflStatsMapper.toGames(null).size(), 'Null games');
        Assert.areEqual(0, NflStatsMapper.toPlayerGameStats(null).size(), 'Null stats');
    }

    // ---- Config ----

    @IsTest
    static void shouldLoadConfig_WhenCalled() {
        NflStatsConfig config = NflStatsConfig.load();

        Assert.isNotNull(config.season, 'Season always resolves');
        Assert.isNotNull(config.enabled, 'Enabled always resolves');
        Assert.isTrue(config.batchSize > 0, 'Batch size is positive');
        Assert.isNotNull(config.inSeasonOnly, 'In-season flag always resolves');
    }

    @IsTest
    static void shouldHoldExplicitValues_WhenConstructed() {
        NflStatsConfig config = new NflStatsConfig(2025, true, 50, false);

        Assert.areEqual(2025, config.season, 'Season');
        Assert.isTrue(config.enabled, 'Enabled');
        Assert.areEqual(50, config.batchSize, 'Batch size');
        Assert.isFalse(config.inSeasonOnly, 'In-season only');
    }
}