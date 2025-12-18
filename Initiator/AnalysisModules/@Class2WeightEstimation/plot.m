function handle = plot(obj)
% Plots a pie chart breakdown of the Class 2 Weight Estimation
if ~isfield(obj.Results,'Parts')
    fprintf('No Class 2 results found, stopping plot.\n')
    return
end
handle = obj.Controller.getFigure(15);
clf
method = obj.Controller.getSetting('C2WeightMethod');
handle.Name = sprintf('%s Class 2 results',method);

% Double figure width
handle.Position(1) = 100;
handle.Position(3) = 1300;

%% OEM breakdown

M = obj.Results.Parts;
FN = fieldnames(M);
for i = 1:length(FN)
    sl1{i} = '1';
    Totals = obj.sumStruct(M.(FN{i}));
    mOEM(i) = Totals.Mass;
    l1{i} = sprintf('%s: %.0f',FN{i},mOEM(i));
end

% Sort masses from small to large
[mOEM,order] = sort(mOEM);
l1 = flip(l1(order));

% Filter out mass-less objects
mOEM = mOEM(mOEM~=0);
l1 = l1(mOEM~=0);
sl1 = sl1(mOEM~=0);

% Make plot
subplot(1,2,1);
pie(mOEM,sl1)
title(sprintf('Operative Empty Mass = %.3f tons',sum(mOEM)/1000))

% Place 0 point at -90 degrees
view(-90,90)

% Place labels at reasonable offset from pie edge
hText = findobj(gca,'Type','text');
for i=1:length(hText)
    hText(i).HorizontalAlignment = 'center';
    hText(i).VerticalAlignment = 'middle';
    ExtentOld = get(hText(i),'Extent');
    hText(i).String = l1{i};
    ExtentNew = get(hText(i),'Extent');
    width_change = ExtentNew(4)-ExtentOld(4);
    offset = sign(ExtentOld(2)).*(width_change/2);
    PositionsOld = get(hText(i),'Position');
    PositionsNew = PositionsOld(:,2) + offset; % add offset in y
    hText(i).Position(2) = PositionsNew*0.92;
end

%% Systems breakdown

FN = fieldnames(M.Systems);
for i = 1:length(FN);
    sl2{i} = '1';
    Totals = obj.sumStruct(M.Systems.(FN{i}));
    mSystems(i) = Totals.Mass;
    l2{i} = sprintf('%s: %.0f',FN{i},mSystems(i));
end

% Sort masses from small to large
[mSystems,order] = sort(mSystems);
l2 = flip(l2(order));

% Make plot
subplot(1,2,2);
pie(mSystems,sl2)
title(sprintf('Systems = %.0f kg',sum(mSystems)))

% Place 0 point at -90 degrees
view(-90,90)

% Place labels at reasonable offset from pie edge
hText = findobj(gca,'Type','text');
for i=1:length(hText)
    hText(i).HorizontalAlignment = 'center';
    hText(i).VerticalAlignment = 'middle';
    ExtentOld = get(hText(i),'Extent');
    hText(i).String = l2{i};
    ExtentNew = get(hText(i),'Extent');
    width_change = ExtentNew(4)-ExtentOld(4);
    offset = sign(ExtentOld(2)).*(width_change/2);
    PositionsOld = get(hText(i),'Position');
    PositionsNew = PositionsOld(:,2) + offset; % add offset in y
    hText(i).Position(2) = PositionsNew*0.92;
end

%% Propulsion Components Breakdown

Engines = obj.Aircraft.findPart('Engine');
types = cellfun(@(p) p.Type,Engines,'UniformOutput',false);
[types,id] = unique(types);

for f = 1:length(types)
    
    handle = obj.Controller.getFigure(15+f);
    clf
    handle.Name = sprintf('Class 2 Propulsion Masses');
    Ename = removeSpaces(Engines{id(f)}.Name);
    E = obj.Results.Parts.(Ename);
    Emass = obj.sumStruct(E).Mass;
    FN = fieldnames(E);
    for i = 1:length(FN)
        sl3{i} = '1';
        mEngine(i) = E.(FN{i}).Mass;
        l3{i} = sprintf('%s: %.0f kg (%.0f%%)',FN{i},mEngine(i), mEngine(i)/Emass*100);
    end
    
    % Sort masses from small to large
    [mEngine,order] = sort(mEngine);
    l3 = flip(l3(order));
    
    % % Filter out mass-less objects
    % mEngine = mEngine(mEngine~=0);
    % l1 = l1(mEngine~=0);
    % sl1 = sl1(mEngine~=0);
    
    % Make plot
    pie(mEngine,sl3)
    title(sprintf('Total Mass of %s = %.0f kg',Ename,sum(mEngine)))
    
    % Place 0 point at -90 degrees
    view(-90,90)
    
    % Place labels at reasonable offset from pie edge
    hText = findobj(gca,'Type','text');
    for i=1:length(hText)
        %     hText(i).HorizontalAlignment = 'center';
        %     hText(i).VerticalAlignment = 'middle';
        %     ExtentOld = get(hText(i),'Extent');
        hText(i).String = l3{i};
        %     ExtentNew = get(hText(i),'Extent');
        %     width_change = ExtentNew(4)-ExtentOld(4);
        %     offset = sign(ExtentOld(2)).*(width_change/2);
        %     PositionsOld = get(hText(i),'Position');
        %     PositionsNew = PositionsOld(:,2) + offset; % add offset in y
        %     hText(i).Position(2) = PositionsNew*0.92;
    end
end

pause(0.0001)

end