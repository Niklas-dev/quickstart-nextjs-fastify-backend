#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}================================${NC}"
}

# Check if required tools are installed
check_requirements() {
    print_header "Checking Requirements"
    
    if ! command -v node &> /dev/null; then
        print_error "Node.js is not installed. Please install Node.js 18+ first."
        exit 1
    fi
    
    if ! command -v npm &> /dev/null; then
        print_error "npm is not installed. Please install npm first."
        exit 1
    fi
    
    # Check Node.js version
    NODE_VERSION=$(node -v | cut -d'v' -f2 | cut -d'.' -f1)
    if [ "$NODE_VERSION" -lt 18 ]; then
        print_error "Node.js version 18+ is required. Current version: $(node -v)"
        exit 1
    fi
    
    print_status "Node.js $(node -v) ✓"
    print_status "npm $(npm -v) ✓"
}

# Get project name from user
get_project_name() {
    if [ -z "$1" ]; then
        read -p "Enter your project name (default: my-fullstack-app): " PROJECT_NAME
        PROJECT_NAME=${PROJECT_NAME:-my-fullstack-app}
    else
        PROJECT_NAME=$1
    fi
    
    # Sanitize project name
    PROJECT_NAME=$(echo "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9-]/-/g')
    print_status "Project name: $PROJECT_NAME"
}

# Create project structure
create_structure() {
    print_header "Creating Project Structure"
    
    if [ -d "$PROJECT_NAME" ]; then
        print_error "Directory $PROJECT_NAME already exists!"
        read -p "Do you want to continue and overwrite? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
        rm -rf "$PROJECT_NAME"
    fi
    
    mkdir -p "$PROJECT_NAME"
    cd "$PROJECT_NAME"
    
    print_status "Created main directory: $PROJECT_NAME"
}

# Setup backend
setup_backend() {
    print_header "Setting Up Backend (Fastify + tRPC + Drizzle + Better Auth)"
    
    mkdir -p backend
    cd backend
    
    # Initialize package.json with fixed dependencies
    print_status "Creating backend package.json..."
    cat > package.json << EOL
{
  "name": "${PROJECT_NAME}-backend",
  "version": "1.0.0",
  "description": "Backend for $PROJECT_NAME",
  "main": "dist/server.js",
  "scripts": {
    "dev": "tsx watch src/server.ts",
    "build": "tsc",
    "start": "node dist/server.js",
    "db:generate": "drizzle-kit generate",
    "db:migrate": "tsx src/scripts/migrate.ts",
    "db:seed": "tsx src/scripts/seed.ts",
    "type-check": "tsc --noEmit"
  },
  "keywords": [],
  "author": "",
  "license": "MIT",
  "dependencies": {
    "@fastify/cors": "^11.1.0",
    "@fastify/helmet": "^13.0.1",
    "@fastify/rate-limit": "^10.3.0",
    "@trpc/client": "^11.5.0",
    "@trpc/server": "^11.5.0",
    "better-auth": "^1.3.7",
    "dotenv": "^17.2.1",
    "drizzle-orm": "^0.44.4",
    "fastify": "^5.5.0",
    "postgres": "^3.4.7",
    "uuid": "^11.1.0",
    "zod": "^4.0.17"
  },
  "devDependencies": {
    "@types/node": "^24.3.0",
    "@types/uuid": "^10.0.0",
    "drizzle-kit": "^0.31.4",
    "tsx": "^4.19.2",
    "typescript": "^5.6.3"
  }
}
EOL
    
    # Create TypeScript config
    print_status "Creating TypeScript configuration..."
    cat > tsconfig.json << EOL
{
  "compilerOptions": {
    "target": "ES2022",
    "lib": ["ES2022"],
    "module": "ESNext",
    "moduleResolution": "node",
    "esModuleInterop": true,
    "allowSyntheticDefaultImports": true,
    "strict": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "outDir": "./dist",
    "rootDir": "./src",
    "baseUrl": ".",
    "paths": {
      "@/*": ["./src/*"]
    }
  },
  "include": ["src/**/*"],
  "exclude": ["node_modules", "dist"]
}
EOL
    
    # Create environment file
    print_status "Creating environment configuration..."
    cat > .env << EOL
# Database
DATABASE_URL="postgresql://username:password@localhost:5432/${PROJECT_NAME//-/_}"

# Better Auth
BETTER_AUTH_SECRET="$(openssl rand -base64 32)"
BETTER_AUTH_URL="http://localhost:3001"

# OAuth (optional - add your own)
# GOOGLE_CLIENT_ID=""
# GOOGLE_CLIENT_SECRET=""
# GITHUB_CLIENT_ID=""
# GITHUB_CLIENT_SECRET=""

# CORS
FRONTEND_URL="http://localhost:3000"

# Server
PORT=3001
NODE_ENV=development
EOL
    
    # Create .env.example
    cp .env .env.example
    sed -i.bak 's/postgresql:\/\/.*"/postgresql:\/\/username:password@localhost:5432\/your_database"/' .env.example
    sed -i.bak 's/BETTER_AUTH_SECRET=".*"/BETTER_AUTH_SECRET="your-secret-key-here"/' .env.example
    rm .env.example.bak 2>/dev/null || true
    
    # Create directory structure
    print_status "Creating backend directory structure..."
    mkdir -p src/{db/{schema,migrations,queries},trpc/routers,routes,plugins,services,lib,types,scripts}
    
    # Create database files
    print_status "Creating database configuration..."
    
    # Drizzle config
    cat > drizzle.config.ts << EOL
import type { Config } from 'drizzle-kit'
import 'dotenv/config'

export default {
  schema: './src/db/schema/*',
  out: './src/db/migrations',
  dialect: 'postgresql',
  dbCredentials: {
    url: process.env.DATABASE_URL!,
  },
} satisfies Config
EOL
    
    # Database connection
    cat > src/db/index.ts << EOL
import { drizzle } from 'drizzle-orm/postgres-js'
import postgres from 'postgres'
import * as schema from './schema'

const connectionString = process.env.DATABASE_URL!

// Disable prefetch as it is not supported for "Transaction" pool mode
const client = postgres(connectionString, { prepare: false })
export const db = drizzle(client, { schema })
EOL
    
    # User schema for Better Auth
    cat > src/db/schema/users.ts << EOL
import { pgTable, text, timestamp, uuid, boolean } from 'drizzle-orm/pg-core'

export const user = pgTable('user', {
  id: text('id').primaryKey(),
  name: text('name').notNull(),
  email: text('email').notNull().unique(),
  emailVerified: boolean('emailVerified').notNull(),
  image: text('image'),
  createdAt: timestamp('createdAt').notNull(),
  updatedAt: timestamp('updatedAt').notNull(),
})

export const session = pgTable('session', {
  id: text('id').primaryKey(),
  expiresAt: timestamp('expiresAt').notNull(),
  token: text('token').notNull().unique(),
  createdAt: timestamp('createdAt').notNull(),
  updatedAt: timestamp('updatedAt').notNull(),
  ipAddress: text('ipAddress'),
  userAgent: text('userAgent'),
  userId: text('userId').notNull().references(() => user.id),
})

export const account = pgTable('account', {
  id: text('id').primaryKey(),
  accountId: text('accountId').notNull(),
  providerId: text('providerId').notNull(),
  userId: text('userId').notNull().references(() => user.id),
  accessToken: text('accessToken'),
  refreshToken: text('refreshToken'),
  idToken: text('idToken'),
  accessTokenExpiresAt: timestamp('accessTokenExpiresAt'),
  refreshTokenExpiresAt: timestamp('refreshTokenExpiresAt'),
  scope: text('scope'),
  password: text('password'),
  createdAt: timestamp('createdAt').notNull(),
  updatedAt: timestamp('updatedAt').notNull(),
})

export const verification = pgTable('verification', {
  id: text('id').primaryKey(),
  identifier: text('identifier').notNull(),
  value: text('value').notNull(),
  expiresAt: timestamp('expiresAt').notNull(),
  createdAt: timestamp('createdAt'),
  updatedAt: timestamp('updatedAt'),
})
EOL
    
    # Schema index
    cat > src/db/schema/index.ts << EOL
export * from './users'
EOL
    
    # Auth configuration with your requested setup
    cat > src/lib/auth.ts << EOL
import { betterAuth } from "better-auth";
import { drizzleAdapter } from "better-auth/adapters/drizzle";
import { db } from "../db";
import * as schema from "@/db/schema";
import { v4 as uuidv4 } from "uuid";

export const auth = betterAuth({
  database: drizzleAdapter(db, {
    provider: "pg", // or "pg" or "mysql"
    schema: schema,
  }),
  trustedOrigins: ["http://localhost:3000"],
  emailAndPassword: {
    enabled: true,
  },
  socialProviders: {
    // Uncomment and configure as needed
    // google: {
    //   clientId: process.env.GOOGLE_CLIENT_ID!,
    //   clientSecret: process.env.GOOGLE_CLIENT_SECRET!,
    // },
    // github: {
    //   clientId: process.env.GITHUB_CLIENT_ID!,
    //   clientSecret: process.env.GITHUB_CLIENT_SECRET!,
    // },
  },
  advanced: {
    database: {
      generateId: () => uuidv4(),
    },
  },
});
EOL
    
    # tRPC context
    cat > src/trpc/context.ts << EOL
import type { CreateFastifyContextOptions } from '@trpc/server/adapters/fastify'
import { auth } from '../lib/auth'

export async function createContext({ req, res }: CreateFastifyContextOptions) {
  try {
    const session = await auth.api.getSession({ headers: req.headers })
    
    return {
      req,
      res,
      user: session?.user ?? null,
      session: session?.session ?? null,
    }
  } catch (error) {
    return {
      req,
      res,
      user: null,
      session: null,
    }
  }
}

export type Context = Awaited<ReturnType<typeof createContext>>
EOL
    
    # tRPC setup
    cat > src/trpc/trpc.ts << EOL
import { initTRPC, TRPCError } from '@trpc/server'
import type { Context } from './context'
import { ZodError } from 'zod'

const t = initTRPC.context<Context>().create({
  errorFormatter({ shape, error }) {
    return {
      ...shape,
      data: {
        ...shape.data,
        zodError:
          error.cause instanceof ZodError ? error.cause.flatten() : null,
      },
    }
  },
})

export const router = t.router
export const publicProcedure = t.procedure

export const protectedProcedure = t.procedure.use(({ ctx, next }) => {
  if (!ctx.user) {
    throw new TRPCError({ code: 'UNAUTHORIZED' })
  }
  return next({
    ctx: {
      ...ctx,
      user: ctx.user,
    },
  })
})
EOL
    
    # Auth router
    cat > src/trpc/routers/auth.ts << EOL
import { router, publicProcedure, protectedProcedure } from '../trpc'

export const authRouter = router({
  getSession: publicProcedure.query(({ ctx }) => {
    return {
      user: ctx.user,
      session: ctx.session,
    }
  }),

  getProfile: protectedProcedure.query(({ ctx }) => {
    return ctx.user
  }),
})
EOL
    
    # User router
    cat > src/trpc/routers/users.ts << EOL
import { router, publicProcedure, protectedProcedure } from '../trpc'
import { z } from 'zod'
import { db } from '../../db'
import { user } from '../../db/schema'
import { eq } from 'drizzle-orm'

export const userRouter = router({
  getById: publicProcedure
    .input(z.object({ id: z.string() }))
    .query(async ({ input }) => {
      const foundUser = await db.query.user.findFirst({
        where: eq(user.id, input.id),
      })
      return foundUser
    }),

  getProfile: protectedProcedure.query(({ ctx }) => {
    return ctx.user
  }),
})
EOL
    
    # Root router
    cat > src/trpc/root.ts << EOL
import { router } from './trpc'
import { authRouter } from './routers/auth'
import { userRouter } from './routers/users'

export const appRouter = router({
  auth: authRouter,
  user: userRouter,
})

export type AppRouter = typeof appRouter
EOL
    
    # CORS plugin
    cat > src/plugins/cors.ts << EOL
import fp from 'fastify-plugin'
import cors from '@fastify/cors'

export default fp(async function (fastify) {
  await fastify.register(cors, {
    origin: process.env.FRONTEND_URL || 'http://localhost:3000',
    credentials: true,
  })
})
EOL
    
    # tRPC plugin
    cat > src/plugins/trpc.ts << EOL
import fp from 'fastify-plugin'
import { fastifyTRPCPlugin } from '@trpc/server/adapters/fastify'
import { appRouter } from '../trpc/root'
import { createContext } from '../trpc/context'

export default fp(async function (fastify) {
  await fastify.register(fastifyTRPCPlugin, {
    prefix: '/trpc',
    trpcOptions: {
      router: appRouter,
      createContext,
    },
  })
})
EOL
    
    # Auth routes
    cat > src/routes/auth.ts << EOL
import type { FastifyInstance } from 'fastify'
import { auth } from '../lib/auth'

export default async function authRoutes(fastify: FastifyInstance) {
  fastify.route({
    method: ['GET', 'POST'],
    url: '/api/auth/*',
    async handler(request, reply) {
      try {
        // Construct request URL
        const url = new URL(request.url, \`http://\${request.headers.host}\`)
        
        // Convert Fastify headers to standard Headers object
        const headers = new Headers()
        Object.entries(request.headers).forEach(([key, value]) => {
          if (value) headers.append(key, value.toString())
        })
        
        // Create Fetch API-compatible request
        const req = new Request(url.toString(), {
          method: request.method,
          headers,
          body: request.body ? JSON.stringify(request.body) : undefined,
        })
        
        // Process authentication request
        const response = await auth.handler(req)
        
        // Forward response to client
        reply.status(response.status)
        response.headers.forEach((value, key) => reply.header(key, value))
        
        return response.body
      } catch (error) {
        request.log.error(error, 'Auth handler error')
        reply.status(500)
        return { error: 'Authentication service error' }
      }
    },
  })
}
EOL
    
    # Health routes
    cat > src/routes/health.ts << EOL
import type { FastifyInstance } from 'fastify'

export default async function healthRoutes(fastify: FastifyInstance) {
  fastify.get('/health', async () => {
    return { 
      status: 'ok', 
      timestamp: new Date().toISOString(),
      service: '${PROJECT_NAME}-backend'
    }
  })
}
EOL
    
    # App setup
    cat > src/app.ts << EOL
import Fastify from 'fastify'
import helmet from '@fastify/helmet'
import rateLimit from '@fastify/rate-limit'

// Plugins
import cors from './plugins/cors'
import trpc from './plugins/trpc'

// Routes
import authRoutes from './routes/auth'
import healthRoutes from './routes/health'

export function buildApp() {
  const fastify = Fastify({
    logger: {
      level: process.env.NODE_ENV === 'production' ? 'info' : 'debug'
    },
  })

  // Security plugins
  fastify.register(helmet, {
    crossOriginEmbedderPolicy: false
  })
  
  fastify.register(rateLimit, {
    max: 100,
    timeWindow: '1 minute',
  })

  // Custom plugins
  fastify.register(cors)
  fastify.register(trpc)

  // Routes
  fastify.register(authRoutes)
  fastify.register(healthRoutes)

  return fastify
}
EOL
    
    # Server
    cat > src/server.ts << EOL
import 'dotenv/config'
import { buildApp } from './app'

const start = async () => {
  const app = buildApp()

  try {
    const port = parseInt(process.env.PORT || '3001')
    await app.listen({ port, host: '0.0.0.0' })
    console.log(\`🚀 Backend server running on http://localhost:\${port}\`)
  } catch (err) {
    app.log.error(err)
    process.exit(1)
  }
}

start()
EOL
    
    # Migration script
    cat > src/scripts/migrate.ts << EOL
import 'dotenv/config'
import { migrate } from 'drizzle-orm/postgres-js/migrator'
import { drizzle } from 'drizzle-orm/postgres-js'
import postgres from 'postgres'

async function main() {
  const connectionString = process.env.DATABASE_URL!
  const migrationClient = postgres(connectionString, { max: 1 })
  const db = drizzle(migrationClient)
  
  await migrate(db, { migrationsFolder: './src/db/migrations' })
  console.log('✅ Migrations completed!')
  
  await migrationClient.end()
  process.exit(0)
}

main().catch((err) => {
  console.error('❌ Migration failed!')
  console.error(err)
  process.exit(1)
})
EOL
    
    # Create .gitignore
    cat > .gitignore << EOL
# Dependencies
node_modules/
npm-debug.log*
yarn-debug.log*
yarn-error.log*

# Environment variables
.env
.env.local
.env.development.local
.env.test.local
.env.production.local

# Build outputs
dist/
build/
.next/

# IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Logs
*.log
logs/
EOL
    
    print_status "Backend setup completed!"
    cd ..
}

# Setup frontend
setup_frontend() {
    print_header "Setting Up Frontend (Next.js 15 + tRPC + Better Auth)"
    
    print_status "Creating Next.js application..."
    npx create-next-app@latest frontend --typescript --app --src
    
    cd frontend
    
    # Install required dependencies
    print_status "Installing tRPC and auth dependencies..."
    npm install @trpc/client @trpc/server @trpc/react-query @trpc/next @tanstack/react-query better-auth
    
    # Create environment file
    cat > .env.local << EOL
NEXT_PUBLIC_API_URL=http://localhost:3001
BETTER_AUTH_URL=http://localhost:3001
EOL
    
    # Create lib directory
    mkdir -p src/lib
    
    # Create updated tRPC lib with separate client
    cat > src/lib/trpc.ts << 'EOL'
import { createTRPCReact } from "@trpc/react-query";
import { createTRPCClient, httpBatchLink } from "@trpc/client";
import type { AppRouter } from "../../../backend/src/trpc/root";

export const trpc = createTRPCReact<AppRouter>();

export const trpcClient = createTRPCClient<AppRouter>({
  links: [
    httpBatchLink({
      url: "http://localhost:3001/trpc",
      fetch(url, options) {
        return fetch(url, {
          ...options,
          credentials: "include",
        });
      },
    }),
  ],
});
EOL
    
    # Create auth lib
    cat > src/lib/auth.ts << 'EOL'
'use client'

import { createAuthClient } from 'better-auth/react'

export const authClient = createAuthClient({
  baseURL: process.env.NEXT_PUBLIC_API_URL,
})

export const { 
  signIn, 
  signOut, 
  signUp, 
  useSession,
  getSession,
  updateUser
} = authClient
EOL
    
    # Create providers directory
    mkdir -p src/components/providers
    
    # Create updated tRPC provider
    cat > src/components/providers/trpc-provider.tsx << 'EOL'
"use client";

import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { trpc, trpcClient } from "@/lib/trpc";
import { useState } from "react";

export function TRPCProvider({ children }: { children: React.ReactNode }) {
  const [queryClient] = useState(
    () =>
      new QueryClient({
        defaultOptions: {
          queries: {
            staleTime: 60 * 1000, // 1 minute
          },
        },
      })
  );

  return (
    <trpc.Provider client={trpcClient} queryClient={queryClient}>
      <QueryClientProvider client={queryClient}>{children}</QueryClientProvider>
    </trpc.Provider>
  );
}
EOL
    
    # Update root layout
    cat > src/app/layout.tsx << EOL
import type { Metadata } from 'next'
import { Inter } from 'next/font/google'
import './globals.css'
import { TRPCProvider } from '@/components/providers/trpc-provider'

const inter = Inter({ subsets: ['latin'] })

export const metadata: Metadata = {
  title: '${PROJECT_NAME}',
  description: 'Full-stack app with Next.js, Fastify, tRPC, and Better Auth',
}

export default function RootLayout({
  children,
}: {
  children: React.ReactNode
}) {
  return (
    <html lang="en">
      <body className={inter.className}>
        <TRPCProvider>
          {children}
        </TRPCProvider>
      </body>
    </html>
  )
}
EOL
    
    # Create updated home page based on the provided code
    cat > src/app/page.tsx << 'EOL'
"use client";

import { trpc } from "@/lib/trpc";
import { useSession, signIn, signOut, signUp } from "@/lib/auth";
import { useState } from "react";

export default function Home() {
  const { data: session, isPending: sessionLoading } = useSession();
  const { data: profile } = trpc.auth.getSession.useQuery();
  const {
    data: userData,
    isLoading: userDataLoading,
    error: userDataError,
  } = trpc.auth.getProfile.useQuery(undefined, {
    enabled: !!session?.user && !sessionLoading, // Wait for session to load AND user to exist
    retry: false, // Don't retry on auth failures
  });
  const [email, setEmail] = useState("test@example.com");
  const [password, setPassword] = useState("password123");
  const [name, setName] = useState("Test User");

  const handleSignIn = async () => {
    try {
      await signIn.email({ email, password });
    } catch (error) {
      console.error("Sign in failed:", error);
    }
  };

  const handleSignUp = async () => {
    try {
      await signUp.email({ email, password, name });
    } catch (error) {
      console.error("Sign up failed:", error);
    }
  };

  if (sessionLoading || (session?.user && userDataLoading)) {
    return (
      <main className="container mx-auto p-8">
        <div className="text-center">Loading...</div>
      </main>
    );
  }

  return (
    <main className="container mx-auto p-8 max-w-2xl">
      <h1 className="text-4xl font-bold mb-8 text-center">${PROJECT_NAME}</h1>
      <div className="bg-white shadow-lg rounded-lg p-6">
        {session?.user ? (
          <div className="text-center">
            <h2 className="text-2xl font-semibold mb-4">Welcome back!</h2>
            <div className="mb-4">
              <p className="text-gray-600">Name: {session.user.name}</p>
              <p className="text-gray-600">Email: {session.user.email}</p>
              {userData && (
                <>
                  {userData.id && (
                    <p className="text-gray-600">User ID: {userData.id}</p>
                  )}
                  {userData.createdAt && (
                    <p className="text-gray-600">
                      Member since:{" "}
                      {new Date(userData.createdAt).toLocaleDateString()}
                    </p>
                  )}
                </>
              )}
              {userDataError && (
                <p className="text-red-500 text-sm">
                  Could not load additional profile data
                </p>
              )}
            </div>
            <button
              onClick={() => signOut()}
              className="bg-red-500 hover:bg-red-600 text-white px-6 py-2 rounded-md transition-colors"
            >
              Sign Out
            </button>
          </div>
        ) : (
          <div>
            <h2 className="text-2xl font-semibold mb-6 text-center">
              Get Started
            </h2>
            <div className="space-y-4 mb-6">
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">
                  Name
                </label>
                <input
                  type="text"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  className="w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500"
                  placeholder="Your name"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">
                  Email
                </label>
                <input
                  type="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  className="w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500"
                  placeholder="your@email.com"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">
                  Password
                </label>
                <input
                  type="password"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  className="w-full px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500"
                  placeholder="Password"
                />
              </div>
            </div>
            <div className="flex space-x-4">
              <button
                onClick={handleSignUp}
                className="flex-1 bg-green-500 hover:bg-green-600 text-white px-6 py-2 rounded-md transition-colors"
              >
                Sign Up
              </button>
              <button
                onClick={handleSignIn}
                className="flex-1 bg-blue-500 hover:bg-blue-600 text-white px-6 py-2 rounded-md transition-colors"
              >
                Sign In
              </button>
            </div>
          </div>
        )}
      </div>

      <div className="mt-8 text-center text-gray-500 text-sm">
        <p>🚀 Your full-stack app is ready!</p>
        <p>
          Backend:{" "}
          <a
            href="http://localhost:3001/health"
            target="_blank"
            className="text-blue-500 hover:underline"
          >
            localhost:3001
          </a>
        </p>
        <p>
          Frontend:{" "}
          <a
            href="http://localhost:3000"
            className="text-blue-500 hover:underline"
          >
            localhost:3000
          </a>
        </p>
      </div>
    </main>
  );
}
EOL
    
    print_status "Frontend setup completed!"
    cd ..
}

# Create root configuration files
create_root_files() {
    print_header "Creating Root Configuration Files"
    
    # Create root package.json for workspace with tsx
    cat > package.json << EOL
{
  "name": "${PROJECT_NAME}",
  "version": "1.0.0",
  "description": "Full-stack TypeScript application",
  "private": true,
  "scripts": {
    "dev": "concurrently \"npm run dev:backend\" \"npm run dev:frontend\"",
    "dev:backend": "cd backend && npm run dev",
    "dev:frontend": "cd frontend && npm run dev",
    "build": "npm run build:backend && npm run build:frontend",
    "build:backend": "cd backend && npm run build",
    "build:frontend": "cd frontend && npm run build",
    "install:all": "cd backend && npm install && cd ../frontend && npm install && cd .."
  },
  "devDependencies": {
    "concurrently": "^8.2.2",
    "tsx": "^4.19.2"
  },
  "keywords": [
    "typescript",
    "nextjs",
    "fastify",
    "trpc",
    "drizzle",
    "better-auth",
    "fullstack"
  ],
  "author": "",
  "license": "MIT"
}
EOL
    
    # Create root README
    cat > README.md << EOL
# ${PROJECT_NAME}

Full-stack TypeScript application with Next.js 15, Fastify, tRPC, Drizzle ORM, and Better Auth.

## Architecture

- **Frontend**: Next.js 15 (App Router) + tRPC Client + Better Auth Client
- **Backend**: Fastify + tRPC Server + Drizzle ORM + Better Auth
- **Database**: PostgreSQL
- **Type Safety**: End-to-end with tRPC

## Development Setup

### Prerequisites

- Node.js 18+
- PostgreSQL database

### 1. Install Dependencies

\`\`\`bash
# Install root dependencies
npm install

# Install backend dependencies
cd backend && npm install

# Install frontend dependencies
cd ../frontend && npm install
\`\`\`

### 2. Database Setup

Create a PostgreSQL database and update the \`DATABASE_URL\` in \`backend/.env\`:

\`\`\`bash
# Example for local PostgreSQL
createdb ${PROJECT_NAME//-/_}
\`\`\`

### 3. Backend Setup

\`\`\`bash
cd backend
npm run db:generate  # Generate migrations
npm run db:migrate   # Run migrations
npm run dev         # Start development server on :3001
\`\`\`

### 4. Frontend Setup

\`\`\`bash
cd frontend
npm run dev         # Start development server on :3000
\`\`\`

### 5. Access Your App

- Frontend: http://localhost:3000
- Backend API: http://localhost:3001
- Health Check: http://localhost:3001/health

## Project Structure

\`\`\`
${PROJECT_NAME}/
├── backend/          # Fastify backend
│   ├── src/
│   │   ├── db/       # Database schema & queries
│   │   ├── trpc/     # tRPC routers & procedures
│   │   ├── routes/   # HTTP routes (auth, webhooks)
│   │   ├── plugins/  # Fastify plugins
│   │   └── lib/      # Utilities (Better Auth config)
│   └── .env          # Backend environment variables
├── frontend/         # Next.js frontend
│   ├── src/
│   │   ├── app/      # Next.js 15 App Router
│   │   ├── components/ # React components
│   │   └── lib/      # Client utilities (tRPC, Better Auth)
│   └── .env.local    # Frontend environment variables
└── README.md
\`\`\`

## Available Scripts

### Root
- \`npm run dev\` - Start both backend and frontend
- \`npm run install:all\` - Install dependencies in all workspaces

### Backend
- \`npm run dev\` - Start development server
- \`npm run build\` - Build for production
- \`npm run db:generate\` - Generate database migrations
- \`npm run db:migrate\` - Run database migrations

### Frontend
- \`npm run dev\` - Start development server
- \`npm run build\` - Build for production
- \`npm run lint\` - Run ESLint

## Deployment

Both frontend and backend can be deployed independently:

- **Frontend**: Vercel, Netlify, or any static hosting
- **Backend**: Railway, Fly.io, or any Node.js hosting

## Features

- ✅ Full-stack TypeScript with end-to-end type safety
- ✅ Authentication with Better Auth (email/password + social providers)
- ✅ Database ORM with Drizzle
- ✅ Real-time API with tRPC
- ✅ Modern React with Next.js 15
- ✅ Fast backend with Fastify
- ✅ Hot reload in development
- ✅ Production ready

## Next Steps

1. Configure your database connection in \`backend/.env\`
2. Add OAuth providers in Better Auth configuration
3. Create your data models in \`backend/src/db/schema/\`
4. Build tRPC procedures in \`backend/src/trpc/routers/\`
5. Add frontend components and pages
6. Configure deployment environments

## Troubleshooting

### Common Issues

1. **Database connection issues**: Make sure PostgreSQL is running and the DATABASE_URL is correct
2. **CORS errors**: Check that FRONTEND_URL in backend/.env matches your frontend URL
3. **Auth not working**: Verify BETTER_AUTH_SECRET is set and URLs match

### Getting Help

- Check the logs in both backend and frontend consoles
- Ensure all dependencies are installed with \`npm install\`
- Verify environment variables are properly set

## License

MIT License - feel free to use this template for your projects!
EOL
    
    # Create root .gitignore
    cat > .gitignore << EOL
# Dependencies
node_modules/
npm-debug.log*
yarn-debug.log*
yarn-error.log*
pnpm-debug.log*

# Environment variables
.env
.env.local
.env.development.local
.env.test.local
.env.production.local

# Build outputs
dist/
build/
.next/
out/

# IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Logs
*.log
logs/

# Runtime data
pids
*.pid
*.seed
*.pid.lock

# Coverage directory used by tools like istanbul
coverage/

# Temporary folders
tmp/
temp/
EOL
    
    print_status "Root configuration files created!"
}

# Create development scripts
create_dev_scripts() {
    print_header "Creating Development Scripts"
    
    # Create a simple start script
    cat > start-dev.sh << 'EOL'
#!/bin/bash

echo "🚀 Starting Full-Stack Development Environment"
echo ""

# Function to check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check if concurrently is available
if command_exists npx && npm list concurrently >/dev/null 2>&1; then
    echo "Starting both servers with concurrently..."
    npm run dev
else
    echo "Concurrently not found. Starting servers individually..."
    echo "You can install it with: npm install"
    echo ""
    echo "Starting backend server..."
    cd backend && npm run dev &
    BACKEND_PID=$!
    
    echo "Starting frontend server..."
    cd frontend && npm run dev &
    FRONTEND_PID=$!
    
    # Wait for both processes
    wait $BACKEND_PID $FRONTEND_PID
fi
EOL
    
    chmod +x start-dev.sh
    
    # Create a setup script
    cat > setup.sh << 'EOL'
#!/bin/bash

echo "🔧 Setting up development environment..."
echo ""

# Install root dependencies (including tsx and concurrently)
echo "Installing root dependencies..."
npm install

# Install backend dependencies in backend folder
echo "Installing backend dependencies..."
cd backend
npm install
cd ..

# Install frontend dependencies in frontend folder
echo "Installing frontend dependencies..."
cd frontend
npm install
cd ..

echo ""
echo "✅ Setup complete!"
echo ""
echo "Next steps:"
echo "1. Set up your PostgreSQL database"
echo "2. Update backend/.env with your database URL"
echo "3. Run database migrations: cd backend && npm run db:generate && npm run db:migrate"
echo "4. Start development servers: ./start-dev.sh or npm run dev"
echo ""
echo "Your app will be available at:"
echo "- Frontend: http://localhost:3000"
echo "- Backend: http://localhost:3001"
EOL
    
    chmod +x setup.sh
    
    print_status "Development scripts created!"
}

# Main execution
main() {
    print_header "Full-Stack TypeScript Template Generator"
    echo "This script will create a production-ready full-stack application with:"
    echo "• Next.js 15 (App Router) Frontend"
    echo "• Fastify Backend with tRPC"
    echo "• Drizzle ORM with PostgreSQL"
    echo "• Better Auth for authentication"
    echo "• End-to-end TypeScript"
    echo ""
    
    check_requirements
    get_project_name "$1"
    create_structure
    setup_backend
    setup_frontend
    create_root_files
    create_dev_scripts
    
    print_header "🎉 Setup Complete!"
    echo ""
    print_status "Your full-stack application has been created successfully!"
    echo ""
    echo "📁 Project structure:"
    echo "   ${PROJECT_NAME}/"
    echo "   ├── backend/     (Fastify + tRPC + Drizzle + Better Auth)"
    echo "   ├── frontend/    (Next.js 15 + tRPC Client + Better Auth Client)"
    echo "   ├── setup.sh     (Install all dependencies)"
    echo "   └── start-dev.sh (Start both servers)"
    echo ""
    echo "🚀 Quick start:"
    echo "   cd ${PROJECT_NAME}"
    echo "   ./setup.sh                          # Install dependencies"
    echo "   # Configure your database in backend/.env"
    echo "   cd backend && npm run db:generate   # Generate migrations"
    echo "   npm run db:migrate                  # Run migrations"
    echo "   cd .. && ./start-dev.sh             # Start development servers"
    echo ""
    echo "🌐 Your app will be available at:"
    echo "   Frontend: http://localhost:3000"
    echo "   Backend:  http://localhost:3001"
    echo ""
    print_status "Happy coding! 🎯"
}

# Run main function with all arguments
main "$@"