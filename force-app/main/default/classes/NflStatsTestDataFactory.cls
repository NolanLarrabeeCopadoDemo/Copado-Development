/**
 * Test helpers for the NFL provider integration: DTO builders, JSON payloads and a queued HTTP mock.
 */
@IsTest
public class NflStatsTestDataFactory {
    /** Returns queued responses in order, repeating the last one when the queue runs out. */
    public class QueuedMock implements HttpCalloutMock {
        private final List<HttpResponse> responses = new List<HttpResponse>();
        public Integer callCount = 0;
        public String lastEndpoint;

        public QueuedMock add(Integer statusCode, String body) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(statusCode);
            response.setBody(body);
            responses.add(response);
            return this;
        }

        public HttpResponse respond(HttpRequest request) {
            lastEndpoint = request.getEndpoint();
            Integer index = callCount < responses.size() ? callCount : responses.size() - 1;
            callCount++;
            return responses[index];
        }
    }

    public static List<NflStatsDTO.TeamDTO> createTeamDtos(Integer count) {
        List<NflStatsDTO.TeamDTO> dtos = new List<NflStatsDTO.TeamDTO>();
        for (Integer i = 0; i < count; i++) {
            NflStatsDTO.TeamDTO dto = new NflStatsDTO.TeamDTO();
            dto.teamCode = 'T' + i;
            dto.name = 'Team ' + i;
            dto.city = 'City ' + i;
            dto.conference = 'AFC';
            dto.division = 'North';
            dtos.add(dto);
        }
        return dtos;
    }

    public static List<NflStatsDTO.PlayerDTO> createPlayerDtos(Integer count) {
        List<NflStatsDTO.PlayerDTO> dtos = new List<NflStatsDTO.PlayerDTO>();
        for (Integer i = 0; i < count; i++) {
            NflStatsDTO.PlayerDTO dto = new NflStatsDTO.PlayerDTO();
            dto.playerId = String.valueOf(1000 + i);
            dto.name = 'Player ' + i;
            dto.teamCode = 'T0';
            dto.position = 'QB';
            dto.status = 'Active';
            dto.jerseyNumber = Math.mod(i, 99) + 1;
            dtos.add(dto);
        }
        return dtos;
    }

    public static List<NflStatsDTO.GameDTO> createGameDtos(Integer count) {
        List<NflStatsDTO.GameDTO> dtos = new List<NflStatsDTO.GameDTO>();
        for (Integer i = 0; i < count; i++) {
            NflStatsDTO.GameDTO dto = new NflStatsDTO.GameDTO();
            dto.gameId = '2025' + i;
            dto.season = 2025;
            dto.week = 1;
            dto.gameDate = Datetime.newInstanceGmt(2025, 9, 7, 17, 0, 0);
            dto.homeTeam = 'T0';
            dto.awayTeam = 'T1';
            dto.homeScore = 21;
            dto.awayScore = 17;
            dto.status = 'Final';
            dtos.add(dto);
        }
        return dtos;
    }

    public static List<NflStatsDTO.PlayerGameStatDTO> createStatDtos(Integer count) {
        List<NflStatsDTO.PlayerGameStatDTO> dtos = new List<NflStatsDTO.PlayerGameStatDTO>();
        for (Integer i = 0; i < count; i++) {
            NflStatsDTO.PlayerGameStatDTO dto = new NflStatsDTO.PlayerGameStatDTO();
            dto.playerId = String.valueOf(1000 + i);
            dto.gameId = '20250';
            dto.passingAttempts = 30;
            dto.passingCompletions = 20;
            dto.passingYards = 250;
            dto.passingTouchdowns = 2;
            dtos.add(dto);
        }
        return dtos;
    }

    public static String teamsJson() {
        return '[{"Key":"KC","Name":"Chiefs","City":"Kansas City","Conference":"AFC","Division":"West"},' +
            '{"Key":"BUF","Name":"Bills","City":"Buffalo","Conference":"AFC","Division":"East"}]';
    }

    public static String playersJson() {
        return '[{"PlayerID":17919,"Name":"Patrick Mahomes","Team":"KC","Position":"QB","Status":"Active","Number":15}]';
    }

    public static String gamesJson() {
        return '[{"GameKey":"202510107","Season":2025,"Week":1,"Date":"2025-09-07T13:00:00","HomeTeam":"BUF",' +
            '"AwayTeam":"KC","HomeScore":null,"AwayScore":null,"Status":"Scheduled"}]';
    }

    public static String statsJson() {
        return '[{"PlayerID":17919,"GameKey":"202510107","PassingAttempts":38,"PassingCompletions":27,"PassingYards":291.0,' +
            '"PassingTouchdowns":2,"PassingInterceptions":1,"RushingYards":12,"ReceivingTargets":0,"Sacks":0.0,"SoloTackles":0}]';
    }
}