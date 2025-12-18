function M = tixiGetFloatMatrix(handle,xpath,nRows,nCols)

M = nan(nRows,nCols);
for iRow = 1:nRows
    for iCol = 1:nCols
        elPath = [xpath '/r[' num2str(iRow) ']/c[' num2str(iCol) ']'];
        M(iRow,iCol) = tixiGetDoubleElement(handle,elPath);
    end
end

end
