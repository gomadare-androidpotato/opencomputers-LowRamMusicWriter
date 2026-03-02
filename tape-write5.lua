--定数定義など
local component = require("component")
local computer = require("computer")
local drive = component.proxy(component.list("tape_drive")())
local gpu = component.proxy(component.list("gpu")())
local safetyMargin = 0.8
local repSafetyMargin = 0.5
local tapesize = drive.getSize()
local maxbackseek = 0-tapesize
--関数の事前定義
local safeWrite

--引数を取得
local arg = {...}
--もし引数が無いならばHELPを出して終了
if #arg == 0 then
 print("第一引数に、テープに書き込む.dfpwm形式の音楽ファイルを指定してください")
 print("write.lua example.dfpwm")
 return
end

--第一引数を読み込むファイル名に
local filename = arg[1]
local binaryfile = io.open(filename,"rb")

--関数定義
local function resetTapePosition()
 drive.seek(maxbackseek)
end
local function getUsableMemory()
 local safeMemory = math.floor(computer.freeMemory() * safetyMargin)
 return math.max(0,safeMemory)
end
local function createblankdata(estimateRepInt,_)
 local minblankdata = string.char(0)
 local usableMemory = math.floor(getUsableMemory() * repSafetyMargin)
 local repInt = math.min(estimateRepInt,usableMemory)
 local blankdata = string.rep(minblankdata,repInt)
 return blankdata,repInt
end
local function getFileSize(file)
 local tmpseek = file:seek()
 file:seek("end",0)
 local filesize = file:seek()
 file:seek("set",tmpseek)
 return filesize
end
local function displayProgressClear(progressHeight,screenWidth,startY)
 local loop = progressHeight - 1
 for i = 0,loop do
  gpu.set(1,startY + i,string.rep(" ",screenWidth))
 end
end
local function displayProgress(totalDataSize,totalWrittenData,loopcount)
 local progressPercent = math.floor(totalWrittenData / totalDataSize * 100)
 local screenWidth,screenHeight = gpu.getResolution()
 local progressHeight = 3
 local startY = screenHeight - progressHeight
 if loopcount == 1 then
  displayProgressClear(progressHeight,screenWidth,startY)
 end
 gpu.set(1,startY,"書き込み済みデータ: " .. totalWrittenData)
 gpu.set(1,startY + 1,"全体量: " .. totalDataSize)
 gpu.set(1,startY + 2,"進捗率: " .. progressPercent)
 if progressPercent == 100 then
  displayProgressClear(progressHeight,screenWidth,startY)
 end

end
local function musicRead(readbyte,file)
 return file:read(readbyte),nil
end
local function write(writeData)
 drive.write(writeData)
end
local function format()
 safeWrite(createblankdata,nil,tapesize,displayProgress)
end
local function musicWrite(musicfile)
 filesize = getFileSize(musicfile)
 safeWrite(musicRead,musicfile,filesize,displayProgress)
end
function safeWrite(datacreator,file,totalDataSize,onProgress)
 resetTapePosition()
 local dataRemaining = totalDataSize
 local totalWrittenData = 0
 local loopcount = 0
 onProgress = onProgress or function() end
 while true do
  loopcount = loopcount + 1
  local writableSize = math.min(getUsableMemory(),dataRemaining)
  local writeData,confirmedWriteSize = datacreator(writableSize,file)
  if confirmedWriteSize == nil then
   confirmedWriteSize = writableSize
  end
  write(writeData)
  --drive.seek(confirmedWriteSize)
  dataRemaining = dataRemaining - confirmedWriteSize
  totalWrittenData = totalWrittenData + confirmedWriteSize
  onProgress(totalDataSize,totalWrittenData,loopcount)
  if dataRemaining <= 0 then
--書き込み後テープのシーク位置を冒頭に巻き戻し
   resetTapePosition()
   break
  end
 end
 
end

--print("関数定義成功")



--フォーマット
print("フォーマット開始")
format()
print("フォーマット終了")
--ファイルの中身を全てテープに書き込み
print("書き込み開始")
musicWrite(binaryfile)

--書き込み終了
print("書き込み終了")

--ラベル名変更
io.write("ラベル名を変更したい場合は書き込んでください\n変更したくない場合はそのままエンターで終了\n")
label = io.read()
--入力された文字列が空白では無いならばラベルを書き込み
if label ~= "" then
 drive.setLabel(label)
end