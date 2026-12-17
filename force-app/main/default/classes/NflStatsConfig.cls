/**
 * Reads the NFL sync configuration from the NFL_Sync_Config__mdt record named Default.
 * Falls back to safe defaults when the record is missing.
 */
public with sharing class NflStatsConfig {
    private static final String DEFAULT_RECORD = 'Default';
    private static final Integer DEFAULT_BATCH_SIZE = 200;

    public Integer season { get; private set; }
    public Boolean enabled { get; private set; }
    public Integer batchSize { get; private set; }
    public Boolean inSeasonOnly { get; private set; }

    /**
     * Builds a config from explicit values, mainly for tests and callers that override settings.
     * @param season Season year
     * @param enabled Whether syncing is enabled
     * @param batchSize Records per batch
     * @param inSeasonOnly Whether syncing is limited to the season window
     */
    public NflStatsConfig(Integer season, Boolean enabled, Integer batchSize, Boolean inSeasonOnly) {
        this.season = season;
        this.enabled = enabled;
        this.batchSize = batchSize;
        this.inSeasonOnly = inSeasonOnly;
    }

    /**
     * @return the active configuration
     */
    public static NflStatsConfig load() {
        NFL_Sync_Config__mdt record = NFL_Sync_Config__mdt.getInstance(DEFAULT_RECORD);
        if (record == null) {
            return new NflStatsConfig(Date.today().year(), false, DEFAULT_BATCH_SIZE, true);
        }
        Integer configuredBatch = record.Batch_Size__c == null ? DEFAULT_BATCH_SIZE : Integer.valueOf(record.Batch_Size__c);
        Integer configuredSeason = record.Season__c == null ? Date.today().year() : Integer.valueOf(record.Season__c);
        return new NflStatsConfig(configuredSeason, record.Enabled__c == true, configuredBatch, record.In_Season_Only__c == true);
    }
}