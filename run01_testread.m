ftPath   = '../../m-lib/fieldtrip/';
addpath(ftPath); ft_defaults;

vp          = 'SGV';
bidsPath    = '../bids/';
eegfilebids = [bidsPath, 'sub-', vp, '/eeg/sub-', vp, '_task-wakeup_eeg.vhdr'];
eventsfile  = [bidsPath, 'sub-', vp, '/eeg/sub-', vp, '_task-wakeup_events.tsv'];

%% continuous
target_freqs = {[4 7], [8 12], [13 30]}; % theta, alpha, beta

cfg = [];
cfg.dataset    = eegfilebids;
continuous_eeg = ft_preprocessing(cfg);

cfg = [];
cfg.bpfilter = 'yes';

cfgres = [];
cfgres.resamplefs = 10;
cfgres.method = 'resample';

eeg        = cell(3,1);
filtered_eeg = NaN(numel(eeg), size(continuous_eeg.trial{1}, 2));

for tfreq  = 1:numel(target_freqs)
    cfg.bpfreq = target_freqs{tfreq};
    eeg{tfreq} = ft_preprocessing(cfg, continuous_eeg);
    tmp        = zscore(eeg{tfreq}.trial{1}, 1);
    tmp(abs(tmp) > 5) = NaN; % artefact removal
    eeg{tfreq}.trial{1} = tmp;
    tmp2 = ft_resampledata(cfgres, eeg{tfreq});
    filtered_eeg(tfreq, :) = mean(eeg{tfreq}.trial{1}, 1);
end

%% smooting
evt = ft_read_event(eventsfile);

seeg = smoothdata(filtered_eeg, 2, 'movmean', 100);
ttime = 0:30/(evt(12).sample-evt(11).sample):30;

cbPalette     = {"#999999"; "#E69F00"; "#56B4E9"; ...
                 "#009E73"; "#F0E442"; "#0072B2"; ...
                 "#D55E00"; "#CC79A7"};
legend_labels = {'theta', 'alpha', 'beta'};

figure;
set(gcf, 'Position', [560 320 700 620], 'Color', 'white');
for k = 1:3
    subplot(3,1,k);
    area(ttime, seeg(k, evt(11).sample:evt(12).sample)', 'FaceAlpha',0.5, ...
    'EdgeAlpha', 0, 'BaseValue', -1.5*10e-17, 'FaceColor', cbPalette{k}); % 10. und 11. bin
    ylim([-1.5 1.5] .*10e-17);
    ylabel('Amplitude (z)');
    text(5, 1*10e-17, legend_labels(k), 'Color', cbPalette{k});
end
xlabel('Time (s)')
sgtitle([char(evt(11).timestamp), ' to ', char(evt(12).timestamp)]);

fig = gcf;
print(fig, './md_images/One_bin_plot.png','-dpng');

% %% segmented
% cfg                    = [];
% cfg.trialfun           = 'ft_trialfun_bids'; % custom trialfun, see ./preproc/ft_trialfun_bids_graspmi.m
% cfg.trialdef.prestim   = 0; 
% cfg.trialdef.poststim  = 30;
% cfg.dataset            = eegfilebids;
% cfg.representation     = 'table';
% 
% cfg = ft_definetrial(cfg);
% 
% %% add preprocessing options and databrowser options to cfg
% cfg.preproc.lpfilter = 'yes';
% cfg.preproc.lpfreq   = 40;
% cfg.preproc.hpfilter = 'yes';
% cfg.preproc.hpfreq   = 1;
% cfg.preproc.demean   = 'yes';
% cfg.continuous   = 'no';
% cfg.channel      = 'all';
% 
% 
% %% manually mark artifacts in data browser and write down bad channels
% cfg = ft_databrowser(cfg);
