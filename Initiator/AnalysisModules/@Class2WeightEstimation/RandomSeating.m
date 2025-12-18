function [RandomOrderedSeats] = RandomSeating(obj,SeatCoord,Arrangement,Pax)

if Pax == 0
    RandomOrderedSeats = [];
    return
end

SeatX = vertcat(SeatCoord{:,1});
SeatZ = vertcat(SeatCoord{:,3});
Aisles = [];
for x = 1:length(SeatCoord(:,1))
    Aisles = [Aisles; ones(length(SeatCoord{x,1}),1)*(length(Arrangement{x})-1)];
end

RevRandomOrderedSeatsX = [];
RevRandomOrderedSeatsZ = [];

[RowXCoord CoordIdx] = unique(SeatX);
RowZCoord = SeatZ(CoordIdx);
noRows = length(RowXCoord);

for r = 1:noRows
    seatsPerRow(r) = length(find(SeatX == RowXCoord(r)));
    noPaxAtOnce(r) = Aisles(find(SeatX == RowXCoord(r),1))*2;
end

paxLoaded = 0;
paxInRow = 0;

rng('default');
rng(2);

i = 1;
while paxLoaded < Pax && i <= noRows
    paxInRow(i) = randi([0,seatsPerRow(i)]);
    paxLoaded = sum(paxInRow);
    i = i+1;
end

remPax = Pax - paxLoaded;
PaxInRowRand = paxInRow;
loadedRows = length(paxInRow);

if remPax < 0
    paxRemoved = 0;
    j = 1;
    rowCycle = 0;
    while paxRemoved < -remPax
        if j > loadedRows && any([rem(j,loadedRows) == 0 rem(j,loadedRows) == 1])
            rowCycle = rowCycle +1;
            n = j-rowCycle*loadedRows;
        elseif j > loadedRows
            n = j-rowCycle*loadedRows;
        else
            n = j;
        end
        if paxInRow(n) ~= 0
            paxInRow(n) = paxInRow(n) -1;
            paxRemoved = paxRemoved + 1;
        end
        j = j+1;
    end
end

j = 1;
rowCycle = 0;
remPaxLoaded = 0;

while remPaxLoaded < remPax
    if j > noRows && rem(j,noRows) == 1
        rowCycle = rowCycle +1;
        n = j-rowCycle*noRows;
    elseif j > noRows
        n = j-rowCycle*noRows;
    else
        n = j;
    end
    if  paxInRow(n) < seatsPerRow(n)
        paxInRow(n) = paxInRow(n) +1;
        remPaxLoaded = remPaxLoaded +1;
    end
    j=j+1;
end

finalPaxLoaded = sum(paxInRow);
emptyRow = [];

if loadedRows < noRows
    remRows = noRows-loadedRows;
    emptyRow = sort(randperm(noRows,remRows));
end
n = 1;
x =1;
emptyRow(end+1) = NaN;
for k = 1:noRows
    if k == emptyRow(n)
        FinalRows(k) = 0;
        n = n+1;
    else
        FinalRows(k) = paxInRow(x);
        x = x+1;
    end
end

StillToSeat = FinalRows;
seat = 1;
block = 1;
rowCycle = 0;
while seat < Pax
    for b = 1:noRows
        for c = 1:noPaxAtOnce(b)
            if StillToSeat(b) > 0
                RandomOrderedSeatsX(seat,1) = RowXCoord(b);
                RandomOrderedSeatsZ(seat,1) = RowZCoord(b);
                SeatBlockX(block,1) = RowXCoord(b);
                SeatBlockZ(block,1) = RowZCoord(b);
                StillToSeat(b) = StillToSeat(b) -1;
                seat = seat+1;
                block = block+1;
            end
        end
    end
RevRandomOrderedSeatsX = [RevRandomOrderedSeatsX; flipud(SeatBlockX)];
RevRandomOrderedSeatsZ = [RevRandomOrderedSeatsZ; flipud(SeatBlockZ)];
block = 1;
SeatBlockX = [];
SeatBlockZ =[];
end

RandomOrderedSeats = {[RandomOrderedSeatsX RandomOrderedSeatsZ],[RevRandomOrderedSeatsX RevRandomOrderedSeatsZ]};

end


