.286
.model small
.stack 100h
.data
	playerMSG db "Hi Player!$" 
	
    ; base game section   
    ball_x dw 160	 ; Default value: 160
	ball_y dw 144	 ; Default value: 144
	ball_x_vel dw 0	 ; Default value: 0
	ball_y_vel dw -1 ; Default value: -1 
	paddle_x dw 144  ; Default value: 144
	paddle_length dw 32 ; Default value: 32

    ; power up section
    latest_powerup_score dw 0 ; Score when the latest powerup was used
    long_paddle_timer dw 0 ; # of loop iterations left for long paddle powerup
    laser_active dw 0 ; 1 = laser shot on screen, 0 else
    laser_x dw 0 ; x-pos of laser pixel
    laser_y dw 0 ; y-pos of laser pixel
.code

; get the functions from the util_br.obj file (needs to be linked)
EXTRN setupGame:PROC, drawBricks:PROC, checkBrickCollision:PROC, sleep:PROC, decreaseLives:PROC, getScore:PROC, clearPaddleZone:PROC

; void drawPixel(int color, int x, int y)
drawPixel:
	color EQU word ptr ss:[bp+4]
	x1 EQU word ptr ss:[bp+6]
	y1 EQU word ptr ss:[bp+8]
	
	push bp
	mov bp, sp
	push bx
	push cx
	push dx
	push es
	
	; set ES to be base address
	mov ax, 0A000h 
	mov es, ax
	
	; BX = (y1 * 320) + x1
	mov bx, x1
	mov cx, 320
	mov ax, y1
    xor dx, dx
	mul cx ; ax = ax * cx = y1 * 320
	add bx, ax
	
	mov dx, color
	mov BYTE PTR es:[bx], dl 
	
	pop es
	pop dx
	pop cx
	pop bx
	pop bp
	
	ret 6 

; void drawHorizontalLine(int color, int x1, int y, int x2)
drawHorizontalLine:
    color_h EQU word ptr ss:[bp+4]
    x1_h EQU word ptr ss:[bp+6]
    y_h EQU word ptr ss:[bp+8]
    x2_h EQU word ptr ss:[bp+10]

    push bp
    mov bp, sp

    push cx

    mov cx, x1_h

drawHorizontalLineLoop:
    cmp cx, x2_h
    jg drawHorizontalLineDone

    push y_h
    push cx
    push color_h
    call drawPixel

    inc cx
    jmp drawHorizontalLineLoop

drawHorizontalLineDone:
    pop cx
    pop bp
    ret 8


; void drawRect(int color, int x1, int y1, int x2, int y2)
drawRect:
    color_r EQU word ptr ss:[bp+4]
    x1_r EQU word ptr ss:[bp+6]
    y1_r EQU word ptr ss:[bp+8]
    x2_r EQU word ptr ss:[bp+10]
    y2_r EQU word ptr ss:[bp+12]

    push bp
    mov bp, sp

    push cx

    mov cx, y1_r

drawRectLoop:
    cmp cx, y2_r
    jg drawRectDone

    ; drawHorizontalLine(color, x1, y, x2)
    push x2_r
    push cx
    push x1_r
    push color_r
    call drawHorizontalLine

    inc cx
    jmp drawRectLoop

drawRectDone:
    pop cx
    pop bp
    ret 10

; void drawPaddle()
drawPaddle:
    push ax
    push bx
    push cx
    push dx

    call clearPaddleZone

    ; horizontal length = (paddle_length - 4) / 2
    mov ax, paddle_length
    sub ax, 4
    mov bx, 2
    xor dx, dx
    div bx
    mov cx, ax

    ; left section - colour 2Ch
    mov bx, paddle_x
    mov ax, bx
    add ax, cx
    dec ax
    push 187
    push ax
    push 184
    push bx
    push 2Ch
    call drawRect

    ; middle section - color 2Dh, width 4
    mov bx, paddle_x
    add bx, cx
    mov ax, bx
    add ax, 3
    push 187
    push ax
    push 184
    push bx
    push 2Dh
    call drawRect

    ; right section - color 2Eh
    mov bx, paddle_x
    add bx, cx
    add bx, 4
    mov ax, paddle_x
    add ax, paddle_length
    dec ax
    push 187
    push ax
    push 184
    push bx
    push 2Eh
    call drawRect

    pop dx
    pop cx
    pop bx
    pop ax
    ret



; void drawBall()
drawBall:
	push ax
	push bx
	push dx

	; erase the ball @ curr position (ball_x, ball_y)
	mov ax, ball_y
	push ax
	mov ax, ball_x
	push ax
	mov ax, 0
	push ax
	call drawPixel

	; update ball_x and ball_y based on their x&y velocities
	mov ax, ball_x_vel
	add ball_x, ax
	mov ax, ball_y_vel
	add ball_y, ax

	; draw the ball @ new position (ball_x, ball_y)
	mov ax, ball_y
	push ax
	mov ax, ball_x
	push ax
	mov ax, 0Fh
	push ax
	call drawPixel

	pop dx
	pop bx
	pop ax
	ret


; int readPixel(int x, int y), returns colour in AL
readPixel:
    x_rp EQU word ptr ss:[bp+4]
    y_rp EQU word ptr ss:[bp+6]

    push bp
    mov bp, sp

    push bx
    push cx
    push dx
    push es

    mov ax, 0A000h
    mov es, ax

    ; offset = y*320 + x
    mov bx, x_rp
    mov cx, 320
    mov ax, y_rp
    xor dx, dx
    mul cx
    add bx, ax

    mov al, BYTE PTR es:[bx]

    pop es
    pop dx
    pop cx
    pop bx
    pop bp
    ret 4


; int checkWallCollision(int x, int y)
checkWallCollision:
    x EQU word ptr ss:[bp+4]
    y EQU word ptr ss:[bp+6]

    push bp
    mov bp, sp

    ; check if ball next to corner (16,32) / (303,32)
	; return 3 if true
    cmp y, 32
    jne checkSideWalls 

    cmp x, 16
    je atWallCorner
    cmp x, 303
    je atWallCorner

    ; check if ball at top wall and not corner (17 <= x <= 302 and y = 32)
	; return 2 if true
    cmp x, 17
    jl noWallCollision
    cmp x, 302
    jg noWallCollision
    mov ax, 2
    jmp checkWallCollisionDone

checkSideWalls:
    ; left/right wall only when y >= 33
    cmp y, 33
    jl noWallCollision

	; check if ball at side wall and not top and not corner
	; return 1 if true
    cmp x, 16
    je atSideWall
    cmp x, 303
    je atSideWall

    jmp noWallCollision

atSideWall:
    mov ax, 1
    jmp checkWallCollisionDone

atWallCorner:
    mov ax, 3
    jmp checkWallCollisionDone

noWallCollision:
	; return 0 indicates no collision
    mov ax, 0

checkWallCollisionDone:
    pop bp
    ret 4



; int checkPaddleCollision()
checkPaddleCollision:
    push bp
    mov bp, sp

    ; only check for paddle collision when ball above paddle zone
    cmp ball_y, 183
    jne noPaddleCollision

    ; read color at (ball_x, ball_y + 1)
    mov ax, ball_y
    inc ax
    push ax 
    mov ax, ball_x
    push ax
    call readPixel 

    ; check which section hit (or if hit at all)
    cmp al, 2Ch
    je hitLeftSection

    cmp al, 2Dh
    je hitMiddleSection

    cmp al, 2Eh
    je hitRightSection

noPaddleCollision:
    mov ax, 0
    jmp checkPaddleCollisionDone

hitLeftSection:
    mov ax, 1
    jmp checkPaddleCollisionDone

hitMiddleSection:
    mov ax, 2
    jmp checkPaddleCollisionDone

hitRightSection:
    mov ax, 3
    jmp checkPaddleCollisionDone


checkPaddleCollisionDone:
    pop bp
    ret


; int handleLaserCollisions()
; return AX = 0 if no collision, else collision
handleLaserCollisions:
    ; check wall collision at (laser_x, laser_y)
    mov ax, laser_y
    push ax
    mov ax, laser_x
    push ax
    call checkWallCollision

    cmp ax, 0
    jne handleLaserCollisionsDone

    ; check brick collision at (laser_x, laser_y) 
    push WORD PTR -1
    push WORD PTR 0
    mov ax, laser_y
    push ax
    mov ax, laser_x
    push ax
    call checkBrickCollision

handleLaserCollisionsDone:
    ret


; void handleCollisions()
handleCollisions:
    push ax

    ; check wall collision and invert ball accordingly
    mov ax, ball_y
    push ax
    mov ax, ball_x
    push ax
    call checkWallCollision

    ; side wall hit
    cmp ax, 1
    je xInvertWall
    ; top wall hit
    cmp ax, 2
    je yInvertWall
    ; wall corner hit
    cmp ax, 3
    je xyInvertWall

    ; no wall collision -> check brick collision
    jmp checkBrick

xInvertWall:
    neg ball_x_vel
    jmp checkBrick

yInvertWall:
    neg ball_y_vel
    jmp checkBrick

xyInvertWall:
    neg ball_x_vel
    neg ball_y_vel
    jmp checkBrick

; check brick collision and invert ball accordingly
checkBrick:
    mov ax, ball_y_vel
    push ax
    mov ax, ball_x_vel
    push ax
    mov ax, ball_y
    push ax
    mov ax, ball_x
    push ax
    call checkBrickCollision

    ; left/right side of brick hit
    cmp ax, 1
    je xInvertBrick
    ; top/bottom of brick hit 
    cmp ax, 2
    je yInvertBrick
    ; corner of brick hit
    cmp ax, 3
    je xyInvertBrick

    ; no brick collision -> check paddle collision
    jmp checkPaddle

xInvertBrick:
    neg ball_x_vel
    jmp checkPaddle

yInvertBrick:
    neg ball_y_vel
    jmp checkPaddle

xyInvertBrick:
    neg ball_x_vel
    neg ball_y_vel
    jmp checkPaddle

; check paddle collision and set velocity accordingly
checkPaddle:
    call checkPaddleCollision

    ; left section paddle hit
    cmp ax, 1
    je paddleLeft
    ; middle section paddle hit
    cmp ax, 2
    je paddleMiddle
    ; right section paddle hit
    cmp ax, 3
    je paddleRight

    ; no paddle collision -> finish collision checks
    jmp handleCollisionsDone

paddleLeft:
    mov ball_x_vel, -1
    mov ball_y_vel, -1
    jmp handleCollisionsDone

paddleMiddle:
    mov ball_x_vel, 0
    mov ball_y_vel, -1
    jmp handleCollisionsDone

paddleRight:
    mov ball_x_vel, 1
    mov ball_y_vel, -1
    jmp handleCollisionsDone

handleCollisionsDone:
    pop ax
    ret


; int resetAfterBallLoss()
resetAfterBallLoss:
    ; reset ball position and velocity
    mov ball_x, 160
    mov ball_y, 144
    mov ball_x_vel, 0
    mov ball_y_vel, -1

    ; reset paddle position and length
    mov paddle_x, 144
    mov paddle_length, 32
    ; reset possible long paddle powerup
    mov long_paddle_timer, 0

    ; erase laser if still on screen, else immediately reset powerup
    cmp laser_active, 0
    je skipLaserErase

    mov ax, laser_y
    push ax
    mov ax, laser_x
    push ax
    mov ax, 0
    push ax
    call drawPixel

skipLaserErase:
    ; reset laser powerup
    mov laser_active, 0

    ; draw paddle in starting position
    call drawPaddle

    ; draw ball at the reset pos
    mov ax, ball_y
    push ax
    mov ax, ball_x
    push ax
    mov ax, 0Fh
    push ax
    call drawPixel

    ; decrease lives
    call decreaseLives

    ret

; int checkPowerUp()
; return AX=1 if curr score >= latest_powerup_score + 50, else 0
checkPowerUp:
    push bx

    call getScore ; AX = curr score
    mov bx, ax 

    mov ax, latest_powerup_score
    add ax, 50 ; AX = required score to powerup 

    cmp bx, ax
    jl cantPowerUp

    mov ax, 1
    jmp checkPowerUpDone

cantPowerUp:
    mov ax, 0

checkPowerUpDone:
    pop bx
    ret

; void markPowerUpUsed()
markPowerUpUsed:
; update latest_powerup_score to the latest score when pow up used
    call getScore
    mov latest_powerup_score, ax
    ret

; void updateLongPaddlePowerUp()
updateLongPaddlePowerUp:
    ; check if long paddle is active
    cmp long_paddle_timer, 0
    je updateLongPaddlePowerUpDone

    ; countdown timer
    dec long_paddle_timer
    cmp long_paddle_timer, 0
    jne updateLongPaddlePowerUpDone

    ; timer done, restore normal paddle
    mov paddle_length, 32
    call drawPaddle

updateLongPaddlePowerUpDone:
    ret


; void updateLaser()
updateLaser:
    ; check if laser active
    cmp laser_active, 0
    je updateLaserDone

    ; erase old laser pixel
    mov ax, laser_y
    push ax
    mov ax, laser_x
    push ax
    mov ax, 0
    push ax
    call drawPixel

    ; move laser up by 1
    dec laser_y

    ; check if it hit top wall/brick & if still active
    call handleLaserCollisions
    cmp ax, 0
    jne deactivateLaser

    ; draw new laser pixel
    mov ax, laser_y
    push ax
    mov ax, laser_x
    push ax
    mov ax, 0Fh
    push ax
    call drawPixel
    jmp updateLaserDone

deactivateLaser:
    mov laser_active, 0

updateLaserDone:
    ret


start:
        mov ax, @data
        mov ds, ax
	
	push OFFSET playerMSG ; do not change this, change the string in the data section only
	push ds
	call setupGame ; change video mode, draw walls & write score, player msg and lives
	call drawPaddle ; draw the paddle
    call drawBricks ; draw the bricks

main_loop:
	call sleep
	call drawBall
	call handleCollisions
    call updateLongPaddlePowerUp
    call updateLaser
	
    ; if ball_y > 199, reset ball
    mov ax, ball_y
    cmp ax, 199
    jle keypressCheck
    jmp resetBall

keypressCheck:
	mov ah, 01h ; check if keyboard is being pressed
	int 16h ; zero flag (zf) is set to 1 if no key pressed
	jz main_loop ; if zero flag set to 1 (no key pressed), loop back

keyboardInput:
	; else get the keyboard input
	mov ah, 00h
	int 16h

	cmp al, 1bh
    jne notExit
	jmp exit

notExit:
    ; check if powerups enabled (1-long paddle, 2-laser)
    cmp al, '1'
    je activateLongPaddle
    cmp al, '2'
    je activateLaser

    ; move paddle checks
    cmp al, 'a'
    je moveLeft
    cmp al, 'A'
    je moveLeft

    cmp al, 'd'
    je moveRight
    cmp al, 'D'
    je moveRight

	jmp main_loop

activateLongPaddle:
    ; check if can use (50/more pts since latest powerup)
    call checkPowerUp
    cmp ax, 1
    jne main_loop

    ; activate the long paddle for 500 loop iterations
    mov paddle_length, 64
    mov long_paddle_timer, 500
    call drawPaddle

    ; mark score when activated
    call markPowerUpUsed
    jmp main_loop

activateLaser:
    ; check if can use (50/more pts since latest powerup)
    call checkPowerUp
    cmp ax, 1
    jne main_loop

    ; only let 1 laser at a time
    cmp laser_active, 0
    jne main_loop

    ; laser_x = paddle_x + (paddle_length / 2)
    mov ax, paddle_length
    mov bx, 2
    xor dx, dx
    div bx ; AX = paddle_length / 2

    add ax, paddle_x
    mov laser_x, ax

    ; laser_y = 183
    mov laser_y, 183
    mov laser_active, 1

    ; draw laser 
    mov ax, laser_y
    push ax
    mov ax, laser_x
    push ax
    mov ax, 0Fh
    push ax
    call drawPixel

    ; mark score when activated
    call markPowerUpUsed
    jmp main_loop


; paddle movement updates 
moveLeft:
    sub paddle_x, 8
    cmp paddle_x, 0
    jge updateLeft
    mov paddle_x, 0

updateLeft:
    call drawPaddle
    jmp main_loop

moveRight:
    add paddle_x, 8

    mov ax, 320
    sub ax, paddle_length

    cmp paddle_x, ax
    jle updateRight
    mov paddle_x, ax

updateRight:
    call drawPaddle
    jmp main_loop


resetBall:
    call resetAfterBallLoss

	; check if still have lives so that user has to press key
    cmp ax, 0
    jle noLivesLeft
    jmp keyboardInput 

noLivesLeft:
    ; no lives so wait keypress then exit
    mov ah, 00h
    int 16h
    jmp exit

exit:
        mov ax, 4f02h ; change video mode back to text
        mov bx, 3
        int 10h

        mov ax, 4c00h ; exit
        int 21h

END start

