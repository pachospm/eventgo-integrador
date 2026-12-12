import {
  ConflictException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { Prisma } from '@prisma/client';
import { compare, hash, hashSync } from 'bcryptjs';
import { randomBytes } from 'node:crypto';
import { PrismaService } from '../prisma/prisma.service';
import type { LoginDto } from './login.dto';
import type { RegisterDto } from './register.dto';

const publicFields = { id: true, name: true, email: true };
const hashCost = 12;
export type PublicUser = { id: number; name: string; email: string };

@Injectable()
export class AuthService {
  // Mantener el coste de bcrypt aun cuando no exista el correo.
  private readonly dummy = hashSync(randomBytes(32).toString('hex'), hashCost);
  constructor(
    private readonly db: PrismaService,
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
  ) {}

  async register({ name, email, password }: RegisterDto) {
    const passwordHash = await hash(password, hashCost);
    let user: PublicUser;
    try {
      user = await this.db.user.create({
        data: { name, email, passwordHash },
        select: publicFields,
      });
    } catch (error) {
      // La restricción de PostgreSQL también cubre registros simultáneos.
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        throw new ConflictException('Este correo ya está registrado.');
      }
      throw error;
    }
    return this.issueSession(user);
  }

  async login({ email, password }: LoginDto) {
    const account = await this.db.user.findUnique({
      where: { email },
      select: { ...publicFields, passwordHash: true },
    });
    const valid = await compare(password, account?.passwordHash ?? this.dummy);
    if (!account || !valid || Buffer.byteLength(password) > 72) {
      throw new UnauthorizedException('Correo o contraseña incorrectos.');
    }
    return this.issueSession(account);
  }

  private async issueSession({ id, name, email }: PublicUser) {
    const expiresIn = this.config.getOrThrow<number>('JWT_SECONDS');
    const accessToken = await this.jwt.signAsync(
      { sub: String(id) },
      { expiresIn, algorithm: 'HS256' },
    );
    return {
      accessToken,
      tokenType: 'Bearer',
      expiresIn,
      user: { id, name, email },
    };
  }

  async authenticate(token: string): Promise<PublicUser> {
    let sub: string;
    try {
      const claims = await this.jwt.verifyAsync<{ sub: string; exp: number }>(
        token,
        { algorithms: ['HS256'] },
      );
      if (
        typeof claims.sub !== 'string' ||
        !/^[1-9]\d{0,9}$/.test(claims.sub) ||
        Number(claims.sub) > 2147483647 ||
        !Number.isInteger(claims.exp)
      )
        throw new Error();
      sub = claims.sub;
    } catch {
      throw new UnauthorizedException();
    }
    const user = await this.db.user.findUnique({
      where: { id: Number(sub) },
      select: publicFields,
    });
    if (!user) throw new UnauthorizedException();
    return user;
  }
}
