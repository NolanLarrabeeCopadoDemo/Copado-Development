/**
 * Provider neutral data transfer objects for NFL statistics.
 */
public class NflStatsDTO {
    /** A team. */
    public class TeamDTO {
        public String teamCode;
        public String name;
        public String city;
        public String conference;
        public String division;
    }

    /** A player. */
    public class PlayerDTO {
        public String playerId;
        public String name;
        public String teamCode;
        public String position;
        public String status;
        public Integer jerseyNumber;
    }

    /** A game. */
    public class GameDTO {
        public String gameId;
        public Integer season;
        public Integer week;
        public Datetime gameDate;
        public String homeTeam;
        public String awayTeam;
        public Integer homeScore;
        public Integer awayScore;
        public String status;
    }

    /** Statistics of one player in one game. */
    public class PlayerGameStatDTO {
        public String playerId;
        public String gameId;
        public Decimal passingAttempts;
        public Decimal passingCompletions;
        public Decimal passingYards;
        public Decimal passingTouchdowns;
        public Decimal interceptionsThrown;
        public Decimal rushingAttempts;
        public Decimal rushingYards;
        public Decimal rushingTouchdowns;
        public Decimal targets;
        public Decimal receptions;
        public Decimal receivingYards;
        public Decimal receivingTouchdowns;
        public Decimal sacks;
        public Decimal tackles;
        public Decimal defensiveInterceptions;
        public Decimal fieldGoalsMade;
    }
}