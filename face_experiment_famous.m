%% Famous vs Non-Famous Face Experiment
% Hausübung Psychtoolbox
% Fixation -> Mask -> Face -> Response
% ------------------------------------

clear;
clc;

try
    %% Setup
    Screen('Preference', 'SkipSyncTests', 1); % NUR für Laptop
    PsychDefaultSetup(2);

    screenNumber = max(Screen('Screens'));
    bgColor = [128 128 128];

    [window, rect] = Screen('OpenWindow', screenNumber, bgColor);
    [xCenter, yCenter] = RectCenter(rect);

    white = WhiteIndex(window);
    black = BlackIndex(window);

    %% Timing (Sekunden)
    fixDur   = 1.0;
    maskMin = 0.3;
    maskMax = 0.7;
    faceDur = 0.1;
    maxRT   = 1.5;

    nTrials = 40;

    %% Keys
    KbName('UnifyKeyNames');
    keyFamous    = KbName('UpArrow');
    keyNonFamous = KbName('DownArrow');
    keyESC       = KbName('ESCAPE');

    %% Load images
    famFiles  = dir(fullfile('famous','*.jpg'));
    nonFiles  = dir(fullfile('nonfamous','*.jpg'));

    nFam  = numel(famFiles);
    nNon  = numel(nonFiles);

    famTex = zeros(1,nFam);
    nonTex = zeros(1,nNon);

    for i = 1:nFam
        img = imread(fullfile('famous',famFiles(i).name));
        famTex(i) = Screen('MakeTexture', window, img);
    end

    for i = 1:nNon
        img = imread(fullfile('nonfamous',nonFiles(i).name));
        nonTex(i) = Screen('MakeTexture', window, img);
    end

    %% Noise mask
    noiseImg = uint8(rand(300,300,3)*255);
    noiseTex = Screen('MakeTexture', window, noiseImg);

    %% Data storage
    data.trial      = (1:nTrials)';
    data.isFamous   = zeros(nTrials,1);
    data.response   = nan(nTrials,1);
    data.correct    = nan(nTrials,1);
    data.RT         = nan(nTrials,1);

    %% Instructions
    Screen('TextSize', window, 28);
    instr = ['Gesichter-Experiment\n\n' ...
             '↑ = Famous\n↓ = Non-Famous\n\n' ...
             'So schnell & korrekt wie möglich antworten.\n\n' ...
             'Leertaste zum Start'];
    DrawFormattedText(window, instr, 'center','center',white);
    Screen('Flip',window);
    KbWait;

    %% Trials
    for t = 1:nTrials

        %% Random condition
        isFamous = rand > 0.5;
        data.isFamous(t) = isFamous;

        %% Fixation
        Screen('TextSize', window, 40);
        DrawFormattedText(window,'+','center','center',black);
        Screen('Flip',window);
        WaitSecs(fixDur);

        %% Mask
        jitter = maskMin + rand*(maskMax-maskMin);
        Screen('DrawTexture',window,noiseTex);
        Screen('Flip',window);
        WaitSecs(jitter);

        %% Face
        if isFamous
            idx = randi(nFam);
            Screen('DrawTexture',window,famTex(idx));
        else
            idx = randi(nNon);
            Screen('DrawTexture',window,nonTex(idx));
        end

        tFace = Screen('Flip',window);

        %% Response collection
        responded = false;
        while GetSecs - tFace < maxRT
            [keyIsDown, secs, keyCode] = KbCheck;
            if keyIsDown && ~responded

                if keyCode(keyESC)
                    error('Experiment aborted by user');
                end

                if keyCode(keyFamous)
                    data.response(t) = 1;
                elseif keyCode(keyNonFamous)
                    data.response(t) = 0;
                end

                if ~isnan(data.response(t))
                    data.RT(t) = secs - tFace;
                    responded = true;
                end
            end
        end

        %% Accuracy
        if ~isnan(data.response(t))
            data.correct(t) = data.response(t) == isFamous;
        else
            data.correct(t) = 0;
        end

        %% Clear
        Screen('FillRect',window,bgColor);
        Screen('Flip',window);
    end

    %% Analysis
    accTotal = mean(data.correct)*100;
    meanRT  = mean(data.RT(data.correct==1),'omitnan');

    %% Results screen
    resultText = sprintf( ...
        'Fertig!\n\nAccuracy: %.1f %%\nMean RT (correct): %.3f s\n\nTaste drücken',
        accTotal, meanRT);

    DrawFormattedText(window,resultText,'center','center',white);
    Screen('Flip',window);
    KbWait;

    %% Save data
    save('results_famous.mat','data','accTotal','meanRT');

    %% Cleanup
    Screen('CloseAll');

catch ME
    Screen('CloseAll');
    rethrow(ME);
end
