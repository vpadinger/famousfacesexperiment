       % Fixation -> De-Pixelated Face (fast->slow) -> Response
% -------------------------------------------------------

clear;
clc;

try
    %% =====================
    % BASIC SETUP
    %% =====================
    Screen('Preference','SkipSyncTests',1); % nur für Übung
    PsychDefaultSetup(2);
    KbName('UnifyKeyNames');

    screenNumber = max(Screen('Screens'));
    bgColor = [128 128 128];

    [window, rect] = Screen('OpenWindow', screenNumber, bgColor);
    [xCenter, yCenter] = RectCenter(rect);

    white = WhiteIndex(window);
    black = BlackIndex(window);

    %% =====================
    % KEYS
    %% =====================
    keyFamous    = KbName('UpArrow');
    keyNonFamous = KbName('DownArrow');
    keyESC       = KbName('ESCAPE');

    %% =====================
    % TIMING & STIMULUS
    %% =====================
    fixDur   = 1.0;
    maxRT    = 1.5;
    nTrials  = 50;   % MUSS gerade sein

    % De-Pixelation: Anfang schnell, Ende langsam
    pixelLevels = [80 60 45 35 25 18 12 8 5 3 1];
    minStepDur  = 0.04;
    maxStepDur  = 0.25;
    maxFinalStepDur = 0.08;

    % Gesicht
    faceSize   = 450;
    posJitter  = 20;   % Pixel

    %% =====================
    % LOAD IMAGES
    %% =====================
    famFiles = [ ...
        dir(fullfile('famous','*.jpg')); ...
        dir(fullfile('famous','*.jpeg')); ...
        dir(fullfile('famous','*.JPG')); ...
        dir(fullfile('famous','*.JPEG')) ];

    nonFiles = [ ...
        dir(fullfile('nonfamous','*.jpg')); ...
        dir(fullfile('nonfamous','*.jpeg')); ...
        dir(fullfile('nonfamous','*.JPG')); ...
        dir(fullfile('nonfamous','*.JPEG')) ];

    if isempty(famFiles) || isempty(nonFiles)
        Screen('CloseAll');
        error('Keine Bilder in famous/ oder nonfamous/');
    end

    nFam = numel(famFiles);
    nNon = numel(nonFiles);

    %% =====================
    % RANDOMIZATION (STRONG)
    %% =====================
    condVec = [ones(nTrials/2,1); zeros(nTrials/2,1)];
    condVec = condVec(randperm(nTrials));

    famOrder = randperm(nFam);
    nonOrder = randperm(nNon);
    famIdx = 1;
    nonIdx = 1;

    %% =====================
    % DATA
    %% =====================
    data.trial    = (1:nTrials)';
    data.isFamous = condVec;
    data.response = nan(nTrials,1);
    data.correct  = nan(nTrials,1);
    data.RT       = nan(nTrials,1);

    %% =====================
    % INSTRUCTIONS
    %% =====================
    Screen('TextSize',window,28);
    instr = ['Experiment zur Gesichtserkennung\n\n' ...
             '↑ = Berühmt\n↓ = Nicht-Berühmt\n\n' ...
             'Antworte so schnell & korrekt wie möglich.\n\n' ...
             'Klicke die Leertaste zum Start'];
    DrawFormattedText(window,instr,'center','center',white);
    Screen('Flip',window);
    KbWait;

    %% =====================
    % TRIAL LOOP
    %% =====================
    nSteps = length(pixelLevels);

    for t = 1:nTrials

        isFamous = condVec(t);

        % ---- Fixation ----
        Screen('TextSize',window,40);
        DrawFormattedText(window,'+','center','center',black);
        Screen('Flip',window);
        WaitSecs(fixDur);

        % ---- Bild auswählen ----
        if isFamous
            if famIdx > length(famOrder)
                famOrder = randperm(nFam);
                famIdx = 1;
            end
            img = imread(fullfile('famous', famFiles(famOrder(famIdx)).name));
            famIdx = famIdx + 1;
        else
            if nonIdx > length(nonOrder)
                nonOrder = randperm(nNon);
                nonIdx = 1;
            end
            img = imread(fullfile('nonfamous', nonFiles(nonOrder(nonIdx)).name));
            nonIdx = nonIdx + 1;
        end

        % ---- Positions-Jitter ----
           dx = randi([-posJitter posJitter]);
        dy  = randi([-posJitter posJitter]);
        dx = randi([-posJitter posJitter]);
dy = randi([-posJitter posJitter]);

faceWidth  = 770;
faceHeight = 660;

dstRect = CenterRectOnPointd( ...
    [0 0 faceWidth faceHeight], xCenter+dx, yCenter+dy);
       
   

        % ---- Progressive De-Pixelation ----
        for p = 1:nSteps
            pixImg = pixelateImage(img, pixelLevels(p));
            tex = Screen('MakeTexture', window, pixImg);

            Screen('DrawTexture', window, tex, [], dstRect);
            Screen('Flip', window);

            rawStepTime = minStepDur + ...
    (p-1)/(nSteps-1) * (maxStepDur - minStepDur);

stepTime = min(rawStepTime, maxFinalStepDur);  

            WaitSecs(stepTime);
            Screen('Close', tex);
        end

        tFace = GetSecs;   % RT ab klarem Gesicht

        % ---- Response ----
        responded = false;
        while GetSecs - tFace < maxRT
            [keyIsDown, secs, keyCode] = KbCheck;
            if keyIsDown && ~responded

                if keyCode(keyESC)
                    error('Abbruch durch ESC');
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

        % ---- Accuracy ----
        if ~isnan(data.response(t))
            data.correct(t) = data.response(t) == isFamous;
        else
            data.correct(t) = 0;
        end

        Screen('FillRect',window,bgColor);
        Screen('Flip',window);
    end

    %% =====================
    % ANALYSIS
    %% =====================
    accTotal = mean(data.correct) * 100;
    meanRT   = mean(data.RT(data.correct==1 & ~isnan(data.RT)));

    %% =====================
    % RESULTS
    %% =====================
    resultText = sprintf( ...
        'Fertig!\n\nAccuracy: %.1f %%\nMean RT (correct): %.3f s\n\nTaste drücken', ...
        accTotal, meanRT);

    DrawFormattedText(window,resultText,'center','center',white);
    Screen('Flip',window);
    KbWait;

    save('results_famous_depixel_random.mat','data','accTotal','meanRT');

    Screen('CloseAll');

catch ME
    Screen('CloseAll');
    rethrow(ME);
end

%% =====================
% HELPER FUNCTION
%% =====================
function imgPix = pixelateImage(img, blockSize)
    smallImg = imresize(img, 1/blockSize, 'nearest');
    imgPix   = imresize(smallImg, size(img(:,:,1)), 'nearest');
end
