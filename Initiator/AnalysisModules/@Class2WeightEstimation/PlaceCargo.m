function [ContMassesFwd,ContMassesBwd,CargoPosFwd,CargoPosBwd] = PlaceCargo(obj,CargoPosFore,CargoPosAft,CargoMass,MaxCargoPerCont,OEM_CG,NoBays)

ReqCont = ceil(CargoMass/MaxCargoPerCont);

ContMassesFwd = MaxCargoPerCont.*ones(ReqCont-1,1);
ContMassesFwd(end+1,1) = CargoMass - sum(ContMassesFwd);
ContMassesBwd = [];

CargoPos = [CargoPosFore; CargoPosAft];
Distances = OEM_CG(1)-CargoPos;
% [~,idSort] = sort(abs(Distances));
% SelectedID = idSort(1:ReqCont);
% foreID = idSort(SelectedID<=length(CargoPosFore));
% aftID = idSort(SelectedID>length(CargoPosFore));
% if isempty(CargoPosFore) || isempty(CargoPosFore)
%     % only one bay so door is located furtherest from OEM cg
%     if isempty(CargoPosFore)
%         SelectedAft = sort(CargoPos(aftID),'descend');
%         SelectedFore = [];
%     else
%         SelectedFore = sort(CargoPos(foreID),'descend');
%         SelectedAft = [];
%     end
% else
%     SelectedFore = sort(CargoPos(foreID),'descend');
%     SelectedAft = sort(CargoPos(aftID),'ascend');
% end
% 
% CargoPosFwd = [SelectedFore; SelectedAft];
% CargoPosBwd = [SelectedAft; SelectedFore];
% ContMassesBwd = [ContMassesFwd(length(SelectedFore)+1:end);ContMassesFwd(1:length(SelectedFore))];
% 
% return
Col = sort([0; Distances(Distances<0)],'descend');
Row = sort([0; Distances(Distances>=0)],'ascend');

% obj.Controller.getFigure(90);
% plot(CargoPos,zeros(length(CargoPos),1),'ks')
% hold on
% plot(OEM_CG(1),0,'rx')


if length(Col) == 1 || length(Row) == 1
    % All containers on one side of CG
    CargoPosFwd = OEM_CG(1)-Distances(1:ReqCont);
    CargoPosBwd = flipud(CargoPosFwd);
    ContMassesBwd = flipud(ContMassesFwd);
    return
end

first = cumsum(Col);
Mat(1,:) = first;
for i = 2:length(Row)
    for j = 1:length(Col)
        Mat(i,j) = Mat(i-1,j)+Row(i);
    end
end

Flipped = fliplr(Mat);
ColCont = length(Col);
k = ColCont-ReqCont-1;

Diags = diag(Flipped,k);
[m BestIdx] = min(abs(Diags));

if k>=0
    ColIdxFlipped = k + BestIdx;
    ColIdx = length(Col)-ColIdxFlipped+1;
    RowIdx = BestIdx;
else
    ColIdxFlipped = BestIdx;
    ColIdx = length(Col)-ColIdxFlipped+1;
    RowIdx = BestIdx +abs(k);
end

if ColIdx == 1
AftIdx = [];
else 
    AftIdx = 2:ColIdx;
end

if RowIdx == 1
    ForeIdx = [];
else
    ForeIdx = 2:RowIdx;
end

CargoPosFwd = OEM_CG(1)-[Row(ForeIdx); Col(AftIdx)];
CargoPosBwd = OEM_CG(1)-[Col(AftIdx); Row(ForeIdx)];
if isempty(CargoPosFore) || isempty(CargoPosAft)
    % only one bay so door is located furtherest from OEM cg
    if isempty(CargoPosFore)
        CargoPosBwd = sort(CargoPosBwd,'descend');
        CargoPosFwd = flipud(CargoPosBwd);
    else
        CargoPosFwd = sort(CargoPosFwd,'descend');
        CargoPosBwd = flipud(CargoPosFwd);
    end
end

temp = CargoPosFwd;
for g = 1:length(CargoPosBwd)
    idx = find(temp == CargoPosBwd(g),1);
    ContMassesBwd(g,1) = ContMassesFwd(idx);
    temp(idx) = NaN;
end

% plot(CargoPosFwd,zeros(length(CargoPosFwd),1),'bx')
end
 